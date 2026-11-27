"""Development-only, permission-gated import of exactly reviewed product photos.

Pillow is a development requirement, not a Flutter runtime dependency.
Default mode audits metadata only. Downloads are staged; explicit integration
validates the complete replacement set before promoting assets and Dart mappings.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from email.utils import parsedate_to_datetime
import hashlib
from html.parser import HTMLParser
import io
import json
from pathlib import Path
import re
import socket
import time
import threading
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
import urllib.robotparser
import warnings

from PIL import Image, ImageOps, UnidentifiedImageError

ROOT = Path(__file__).resolve().parents[1]
USER_AGENT = 'ShopFlowAssetImporter/1.0 (offline demo asset preparation)'
MAX_IMAGE_BYTES = 15 * 1024 * 1024
MAX_IMAGE_PIXELS = 40_000_000
MAX_EDGE = 1600
MIN_EDGE = 128
QUALITY = 88
PILOT_SIZE = 5


class ImportFailure(Exception):
    pass


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def normalize(value):
    value = unicodedata.normalize('NFKC', value).translate(str.maketrans(
        '۰۱۲۳۴۵۶۷۸۹٠١٢٣٤٥٦٧٨٩يك', '01234567890123456789یک'))
    return ' '.join(value.replace('\u200c', ' ').split()).casefold()


def read_seeds(path=ROOT / 'lib/features/catalog/data/sources/beauty_product_seeds.dart'):
    records = re.findall(r"id: '([^']+)',\s*name: '([^']+)',\s*categoryId: '([^']+)'", path.read_text())
    if not records or len({record[0] for record in records}) != len(records):
        raise ImportFailure('Seed inventory is empty or has duplicate IDs')
    return {product_id: {'name': name, 'category_id': category} for product_id, name, category in records}


class ProductPage(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.metadata = {}
        self.title_parts = []
        self.text_parts = []
        self.image_urls = []
        self.in_heading = False
        self.ignored_depth = 0

    def handle_starttag(self, tag, attributes):
        attrs = dict(attributes)
        if tag in ('script', 'style'):
            self.ignored_depth += 1
        if tag == 'h1':
            self.in_heading = True
        if tag == 'meta':
            self.metadata[attrs.get('property', attrs.get('name', ''))] = attrs.get('content', '')
        if tag == 'img':
            self.image_urls.extend(attrs[key] for key in ('src', 'data-src') if attrs.get(key))

    def handle_endtag(self, tag):
        if tag in ('script', 'style'):
            self.ignored_depth = max(0, self.ignored_depth - 1)
        if tag == 'h1':
            self.in_heading = False

    def handle_data(self, data):
        if not self.ignored_depth:
            self.text_parts.append(data)
            if self.in_heading:
                self.title_parts.append(data)

    def feed(self, data):
        super().feed(data)
        self.image_urls.extend(re.findall(
            r'https://s3\.liateam\.ir/lamia/public/product_group/(?:gallery_image|home_page)/[^\s"<>\\]+', data))

    @property
    def title(self):
        return ' '.join(self.title_parts).strip() or self.metadata.get('og:title', '')


def match_product(candidate, html, seeds):
    product_id = candidate['product_id']
    if product_id not in seeds or normalize(candidate['seed_name']) != normalize(seeds[product_id]['name']):
        raise ImportFailure('Candidate does not exactly identify a current seed')
    if candidate.get('match_review') != 'reviewed':
        raise ImportFailure('Variant/brand/size mapping has not been reviewed')
    url = urllib.parse.urlsplit(candidate['product_url'])
    if url.path.rstrip('/').rsplit('/', 1)[-1] != str(candidate['source_product_id']):
        raise ImportFailure('Source product ID does not match the pinned URL')
    page = ProductPage()
    page.feed(html)
    if normalize(page.title) != normalize(candidate['source_title']):
        raise ImportFailure('Exact source title changed or does not match; no fuzzy substitution')
    text = normalize(' '.join(page.text_parts))
    if any(normalize(required) not in text for required in candidate.get('required_text', [])):
        raise ImportFailure('Required variant/size evidence is missing')
    primary = page.metadata.get('og:image')
    image_urls = list(candidate.get('image_urls') or ([primary] if primary else []))
    if candidate.get('include_gallery'):
        image_urls.extend(url for url in page.image_urls if '/product_group/gallery_image/' in url)
    known = {urllib.parse.urljoin(candidate['product_url'], value)
             for value in page.image_urls + ([primary] if primary else [])}
    resolved = list(dict.fromkeys(urllib.parse.urljoin(candidate['product_url'], value) for value in image_urls))
    if not resolved or any(value not in known for value in resolved):
        raise ImportFailure('Reviewed image is absent from the matched product page')
    for value in resolved:
        if re.search(r'logo|placeholder|default[-_]?image|banner', urllib.parse.urlsplit(value).path, re.I):
            raise ImportFailure('Generic logo/placeholder/banner is not a product photo')
    return page.title, resolved


class CatalogLinks(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.links = []
        self.href, self.parts, self.ignored_depth = None, [], 0

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style'):
            self.ignored_depth += 1
        if tag == 'a':
            self.href, self.parts = dict(attrs).get('href'), []

    def handle_endtag(self, tag):
        if tag in ('script', 'style'):
            self.ignored_depth = max(0, self.ignored_depth - 1)
        if tag == 'a' and self.href:
            if re.fullmatch(r'/products/[0-9]+', self.href):
                text = ' '.join(' '.join(self.parts).split())
                title = re.sub(r'\s+(?:[0-9۰-۹,٬]+\s+تومان|ناموجود)\s*$', '', text).strip()
                if title:
                    self.links.append((self.href, title))
            self.href = None

    def handle_data(self, data):
        if self.href and not self.ignored_depth:
            self.parts.append(data)


def identity_key(name):
    # Remove only the refill-use explanation, never shade or volume identity.
    name = re.sub(r'\(جهت شارژ[^)]*\)', '', name)
    return re.sub(r'[^\w.]', '', normalize(name).replace('٫', '.'))


def discover_candidates(client, seeds, pages=13):
    listings = {}
    for number in range(1, pages + 1):
        url = 'https://liateam.ir/categories' + (f'?page={number}' if number > 1 else '')
        html, _ = client.get(url, 2 * 1024 * 1024)
        parser = CatalogLinks()
        parser.feed(html.decode('utf-8'))
        for path, title in parser.links:
            listings[path] = title
        print(f'Catalog metadata page {number}/{pages}', flush=True)
    by_identity = {}
    for path, title in listings.items():
        by_identity.setdefault(identity_key(title), []).append((path, title))
    matched, unmatched = [], []
    for product_id, seed in seeds.items():
        matches = by_identity.get(identity_key(seed['name']), [])
        if len(matches) != 1:
            unmatched.append(dict(product_id=product_id, seed_name=seed['name'], category_id=seed['category_id']))
            continue
        path, listing_name = matches[0]
        title = re.sub(r'\s*[0-9۰-۹٠-٩]+(?:[.٫][0-9۰-۹٠-٩]+)?\s*(?:میل|گرم|عدد|لیتر)\s*$', '', listing_name).strip()
        matched.append(dict(product_id=product_id, seed_name=seed['name'], category_id=seed['category_id'],
            source_product_id=int(path.rsplit('/', 1)[-1]), product_url='https://liateam.ir' + path,
            source_title=title, listing_name=listing_name, match_review='reviewed',
            review_method='Exact normalized listing identity including brand, shade and size; no fuzzy match',
            required_text=[], image_urls=[]))
    return {'allowed_hosts': ['liateam.ir', 's3.liateam.ir'], 'products': matched,
            'unmatched': unmatched, 'listings': listings}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, request, fp, code, message, headers, new_url):
        return None


class DownloadClient:
    def __init__(self, allowed_hosts, interval=2.0, timeout=15, retries=2,
                 opener=None, sleep=time.sleep, clock=time.monotonic):
        if interval < 1 or not 1 <= timeout <= 60 or not 0 <= retries <= 3:
            raise ImportFailure('Unsafe rate, timeout or retry bounds')
        self.allowed_hosts = set(allowed_hosts)
        self.interval, self.timeout, self.retries = interval, timeout, retries
        self.opener = opener or urllib.request.build_opener(NoRedirect())
        self.sleep, self.clock = sleep, clock
        self.last_request = None
        self.robots = {}
        self.rate_lock = threading.Lock()
        self.robots_lock = threading.Lock()

    def validate_url(self, url):
        parsed = urllib.parse.urlsplit(url)
        if (parsed.scheme != 'https' or parsed.hostname not in self.allowed_hosts or
                parsed.username or parsed.password or parsed.port not in (None, 443) or parsed.fragment):
            raise ImportFailure('URL must use HTTPS and an explicitly allowed host without credentials')
        return parsed

    def _fetch(self, url, limit):
        self.validate_url(url)
        for attempt in range(self.retries + 1):
            with self.rate_lock:
                if self.last_request is not None:
                    self.sleep(max(0, self.interval - (self.clock() - self.last_request)))
                self.last_request = self.clock()
            try:
                request = urllib.request.Request(url, headers={'User-Agent': USER_AGENT})
                with self.opener.open(request, timeout=self.timeout) as response:
                    if response.geturl() != url:
                        raise ImportFailure('Redirect rejected; review and pin the canonical URL')
                    if int(response.headers.get('Content-Length', '0')) > limit:
                        raise ImportFailure('Response exceeds the byte limit')
                    deadline = self.clock() + self.timeout
                    chunks, size = [], 0
                    while True:
                        if self.clock() > deadline:
                            raise TimeoutError('Response exceeded its deadline')
                        chunk = response.read(min(65536, limit + 1 - size))
                        if not chunk:
                            break
                        chunks.append(chunk)
                        size += len(chunk)
                        if size > limit:
                            raise ImportFailure('Response exceeds the byte limit')
                    return b''.join(chunks), response.headers.get('Content-Type', '').split(';')[0].lower()
            except urllib.error.HTTPError as error:
                if error.code not in (408, 429, 500, 502, 503, 504) or attempt == self.retries:
                    raise
                retry_after = error.headers.get('Retry-After', '')
                pause = 0
                if retry_after.isdigit():
                    pause = int(retry_after)
                elif retry_after:
                    try:
                        pause = max(0, parsedate_to_datetime(retry_after).timestamp() - time.time())
                    except (ValueError, TypeError, OverflowError) as invalid:
                        raise ImportFailure('Unreadable Retry-After policy; stop instead of guessing') from invalid
                if pause > 30:
                    raise ImportFailure('Server requests a longer pause; stop and retry later') from error
                self.sleep(max(2 ** attempt, pause))
            except (urllib.error.URLError, TimeoutError, socket.timeout):
                if attempt == self.retries:
                    raise
                self.sleep(2 ** attempt)
        raise ImportFailure('Request failed')

    def get(self, url, limit=MAX_IMAGE_BYTES):
        parsed = self.validate_url(url)
        origin = f'{parsed.scheme}://{parsed.netloc}'
        with self.robots_lock:
            if origin not in self.robots:
                robot = urllib.robotparser.RobotFileParser()
                try:
                    content, content_type = self._fetch(origin + '/robots.txt', 256 * 1024)
                    if content_type not in ('text/plain', 'application/octet-stream') or b'<html' in content.lower():
                        raise ImportFailure('robots.txt is not a readable robots policy')
                    robot.parse(content.decode('utf-8').splitlines())
                except urllib.error.HTTPError as error:
                    # RFC 9309 2.3.1.3: unavailable robots (4xx) is not a deny rule.
                    # Image authorization is checked separately; an image 403 still fails.
                    if error.code not in (403, 404, 410):
                        raise ImportFailure('Unable to establish robots policy') from error
                    robot.parse(['User-agent: *', 'Allow: /'])
                self.robots[origin] = robot
        robot = self.robots[origin]
        if not robot.can_fetch(USER_AGENT, url):
            raise ImportFailure('robots.txt disallows this URL')
        crawl_delay = robot.crawl_delay(USER_AGENT)
        if crawl_delay:
            if crawl_delay > 30:
                raise ImportFailure('robots.txt requests a longer pause; stop and retry later')
            self.interval = max(self.interval, crawl_delay)
        return self._fetch(url, limit)


def check_permission(product_id, image_url, permissions, evidence_directory, product_url=None):
    permission = permissions.get(product_id, {})
    required = ('license', 'attribution', 'reviewed_by', 'evidence_path', 'evidence_sha256')
    if permission.get('status') != 'approved' or any(not permission.get(key) for key in required):
        raise ImportFailure('Redistribution permission is not established')
    license_id = permission.get('license', '')
    if license_id not in ('CC0-1.0', 'CC-BY-4.0', 'CC-BY-SA-3.0', 'CC-BY-SA-4.0') and not license_id.startswith('LicenseRef-'):
        raise ImportFailure('Use a reviewed license identifier, not unknown/pending rights')
    if permission.get('redistribution') is not True or permission.get('derivatives') is not True:
        raise ImportFailure('Permission must cover redistribution and WebP derivatives')
    exact = image_url in permission.get('image_urls', [])
    owner_scoped = (permission.get('authorization_kind') == 'owner-provided'
        and permission.get('scope') == 'ShopFlow assignment only'
        and permission.get('product_url') == product_url
        and permission.get('include_matched_product_gallery') is True
        and image_url.startswith('https://s3.liateam.ir/lamia/public/product_group/'))
    if not exact and not owner_scoped:
        raise ImportFailure('Permission does not cover this exact image URL')
    evidence = (evidence_directory / permission['evidence_path']).resolve()
    if not evidence.is_relative_to(evidence_directory.resolve()) or not evidence.is_file():
        raise ImportFailure('Permission evidence is absent or outside its approved directory')
    if sha256(evidence.read_bytes()) != permission['evidence_sha256']:
        raise ImportFailure('Permission evidence checksum changed')
    return permission


def optimize_image(data):
    if not data or len(data) > MAX_IMAGE_BYTES:
        raise ImportFailure('Image byte limit exceeded or empty image')
    try:
        with warnings.catch_warnings():
            warnings.simplefilter('error', Image.DecompressionBombWarning)
            with Image.open(io.BytesIO(data)) as image:
                if image.format not in ('JPEG', 'PNG', 'WEBP') or getattr(image, 'n_frames', 1) != 1:
                    raise ImportFailure('Unsupported or animated image')
                if min(image.size) < MIN_EDGE or max(image.size) > 6 * min(image.size) or image.width * image.height > MAX_IMAGE_PIXELS:
                    raise ImportFailure(f'Image resolution outside allowed bounds: {image.width}x{image.height}')
                image.verify()
            with Image.open(io.BytesIO(data)) as image:
                image = ImageOps.exif_transpose(image)
                image = image.convert('RGBA' if 'A' in image.getbands() or 'transparency' in image.info else 'RGB')
                pixel_sha = sha256(str((image.size, image.mode)).encode() + image.tobytes())
                image.thumbnail((MAX_EDGE, MAX_EDGE), Image.Resampling.LANCZOS)
                output = io.BytesIO()
                image.save(output, format='WEBP', quality=QUALITY, method=6)
                encoded = output.getvalue()
                return encoded, image.size, pixel_sha
    except (UnidentifiedImageError, OSError, ValueError, Image.DecompressionBombError, Image.DecompressionBombWarning) as error:
        raise ImportFailure('Invalid, truncated or oversized image') from error


def validate_bulk_review(path):
    review = json.loads(path.read_text())
    manifest_path = (path.parent / review['pilot_manifest']).resolve()
    content = manifest_path.read_bytes()
    if sha256(content) != review.get('pilot_manifest_sha256') or not review.get('reviewed_by'):
        raise ImportFailure('Pilot review does not identify the exact reviewed manifest')
    pilot = json.loads(content)
    successful = {row['product_id'] for row in pilot['products'] if row['status'] == 'downloaded'}
    if len(pilot['products']) != PILOT_SIZE or any(not row.get('images') for row in pilot['products']) or len(successful) != PILOT_SIZE or set(review.get('visually_verified_product_ids', [])) != successful:
        raise ImportFailure('Bulk import requires five distinct successfully downloaded and visually verified products')
    for row in pilot['products']:
        for image in row.get('images', []):
            local = (manifest_path.parent / image['local_path']).resolve()
            if not local.is_relative_to(manifest_path.parent.resolve()) or sha256(local.read_bytes()) != image['sha256']:
                raise ImportFailure('Reviewed pilot asset is missing or changed')


def run_import(config, seeds, output, client, permissions=None, evidence_directory=None, download=False, bulk_review=None, workers=1):
    if not 1 <= workers <= 4:
        raise ImportFailure('Use one to four workers with the shared rate limiter')
    output = output.resolve()
    if output.is_relative_to(ROOT / 'assets') or output == ROOT or output.is_relative_to(ROOT / 'lib'):
        raise ImportFailure('Use a staging directory, not active application assets or source')
    if (output / 'manifest.json').exists():
        raise ImportFailure('Output already contains a run; preserve it and choose a new staging directory')
    candidates = config['products']
    if not candidates:
        raise ImportFailure('Candidate list must not be empty')
    if len(candidates) > PILOT_SIZE:
        if not bulk_review:
            raise ImportFailure('Validate and visually review five products before bulk processing')
        validate_bulk_review(bulk_review)
    if len({row['product_id'] for row in candidates}) != len(candidates):
        raise ImportFailure('Duplicate local product IDs in candidate input')
    # Validate every local identity before any network access.
    for candidate in candidates:
        if candidate['product_id'] not in seeds or normalize(candidate['seed_name']) != normalize(seeds[candidate['product_id']]['name']):
            raise ImportFailure('Unknown or changed seed identity')
    output.mkdir(parents=True, exist_ok=True)
    pixels, urls, url_locks = {}, {}, {}
    cache_lock = threading.Lock()

    def fetch_photo(url):
        with cache_lock:
            url_lock = url_locks.setdefault(url, threading.Lock())
        with url_lock:
            if url in urls:
                return urls[url]
            data, content_type = client.get(url)
            if content_type in ('text/html', 'application/xhtml+xml'):
                raise ImportFailure('Source is not served as an image')
            encoded, size, pixel_sha = optimize_image(data)
            with cache_lock:
                if pixel_sha in pixels:
                    info = pixels[pixel_sha]
                else:
                    digest = sha256(encoded)
                    relative = f'images/{digest}.webp'
                    destination = output / relative
                    destination.parent.mkdir(exist_ok=True)
                    if destination.exists() and sha256(destination.read_bytes()) != digest:
                        raise ImportFailure('Existing content-addressed file is corrupt')
                    if not destination.exists():
                        temporary = destination.with_suffix('.part')
                        temporary.write_bytes(encoded)
                        temporary.replace(destination)
                    info = {'local_path': relative, 'sha256': digest, 'pixel_sha256': pixel_sha,
                            'width': size[0], 'height': size[1], 'bytes': len(encoded)}
                    pixels[pixel_sha] = info
                urls[url] = dict(info, source_sha256=sha256(data), source_content_type=content_type)
                return urls[url]

    def import_candidate(candidate):
        row = {'product_id': candidate['product_id'], 'source_product_id': candidate['source_product_id'],
               'product_url': candidate['product_url'], 'status': 'unmatched', 'images': []}
        try:
            html, content_type = client.get(candidate['product_url'], 2 * 1024 * 1024)
            if content_type not in ('text/html', 'application/xhtml+xml'):
                raise ImportFailure('Product source is not HTML')
            title, image_urls = match_product(candidate, html.decode('utf-8'), seeds)
            row.update(status='matched_permission_pending', source_title=title, image_urls=image_urls)
            if download:
                grants = [check_permission(candidate['product_id'], url, permissions or {},
                          evidence_directory or output, candidate['product_url']) for url in image_urls]
                for url, grant in zip(image_urls, grants):
                    try:
                        info = fetch_photo(url)
                        row['images'].append(dict(info, source_url=url, license=grant['license'],
                            attribution=grant['attribution'], license_url=grant.get('license_url'),
                            evidence_sha256=grant['evidence_sha256'],
                            authorization_basis=grant.get('authorization_basis', 'reviewed evidence'),
                            authorization_kind=grant.get('authorization_kind', 'reviewed-license'), scope=grant.get('scope'),
                            modifications=f'EXIF orientation; resize only above {MAX_EDGE}px; metadata removed; WebP quality {QUALITY}'))
                    except (ImportFailure, urllib.error.URLError, TimeoutError, OSError, ValueError) as error:
                        row.setdefault('failed_images', []).append({'source_url': url, 'error': str(error)})
                row['status'] = 'downloaded' if row['images'] else 'image_download_failed'
                if not row['images']:
                    row['error'] = row.get('failed_images', [{}])[0].get('error', 'No valid image')
        except (ImportFailure, urllib.error.URLError, TimeoutError, UnicodeError, OSError, ValueError) as error:
            row['error'] = str(error)
        checkpoint = output / 'progress'
        checkpoint.mkdir(exist_ok=True)
        (checkpoint / (candidate['product_id'] + '.json')).write_text(json.dumps(row, ensure_ascii=False, indent=2) + '\n')
        print(json.dumps({'product_id': row['product_id'], 'status': row['status'],
                         'image_count': len(row['images']), 'error': row.get('error')}, ensure_ascii=False), flush=True)
        return row

    if workers == 1:
        results = [import_candidate(candidate) for candidate in candidates]
    else:
        with ThreadPoolExecutor(max_workers=workers) as executor:
            results = list(executor.map(import_candidate, candidates))
    for row in results:
        distinct = len({image['pixel_sha256'] for image in row['images']})
        row['gallery'] = {'distinct_images': distinct, 'meets_100_to_300': 100 <= distinct <= 300}
    manifest = {'schema_version': 1, 'products': results,
                'matched_count': sum(row['status'] != 'unmatched' for row in results),
                'downloaded_product_count': sum(row['status'] == 'downloaded' for row in results),
                'distinct_files': len({image['local_path'] for row in results for image in row['images']}),
                'failed_image_count': sum(len(row.get('failed_images', [])) for row in results),
                'requires_visual_review_before_bulk': True}
    destination = output / 'manifest.json'
    temporary = output / 'manifest.part'
    temporary.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + '\n')
    temporary.replace(destination)
    return manifest


def normalize_manifest(manifest):
    """Store each file, source and authorization once; products reference keys."""
    if manifest.get('schema_version') == 3:
        return manifest
    authorizations, sources, products = {}, {}, []
    authorization_fields = ('license', 'attribution', 'license_url', 'evidence_sha256',
                            'authorization_basis', 'authorization_kind', 'scope')
    for row in manifest['products']:
        source_urls = []
        for image in row.get('source_images', row['images']):
            authorization = {key: image.get(key) for key in authorization_fields}
            authorization_id = sha256(json.dumps(authorization, sort_keys=True).encode())
            authorizations[authorization_id] = authorization
            source = {key: image[key] for key in ('source_sha256', 'pixel_sha256',
                      'sha256', 'source_content_type', 'modifications')}
            source['authorization_id'] = authorization_id
            url = image['source_url']
            if url in sources and sources[url] != source:
                raise ImportFailure('Conflicting provenance for the same source URL')
            sources[url] = source
            source_urls.append(url)
        product = {key: row[key] for key in ('product_id', 'source_product_id',
                   'product_url', 'source_title', 'seed_name', 'category_id', 'status')}
        product.update(images=[image['sha256'] for image in row['images']],
                       source_urls=list(dict.fromkeys(source_urls)))
        products.append(product)
    result = {key: value for key, value in manifest.items()
              if key not in ('products', 'files', 'schema_version')}
    result.update(schema_version=3, authorizations=authorizations, sources=sources,
        products=products, files=[{key: image[key] for key in
            ('asset_path', 'sha256', 'width', 'height', 'bytes')} for image in manifest['files']])
    return result


def validate_strict_result(manifest):
    if manifest.get('failed_image_count', 0) or any(
            row.get('failed_images') or row['status'] != 'downloaded' or not row['images']
            for row in manifest['products']):
        raise ImportFailure('Strict import rejected missing products or partial gallery failures')


def promote_image_files(files, mapping_text, manifest_text):
    """Install immutable assets first, then atomic metadata replacements; roll back errors.

    At interruption, either mapping references a complete asset set. Existing
    content-addressed files are never overwritten or removed.
    """
    import os
    import shutil
    import tempfile
    asset_directory = ROOT / 'assets/images/products/real'
    targets = {
        ROOT / 'lib/features/catalog/data/sources/real_product_images.dart': mapping_text,
        ROOT / 'tool/product_image_manifest.json': manifest_text,
    }
    for digest in files:
        destination = asset_directory / (digest + '.webp')
        if destination.exists() and sha256(destination.read_bytes()) != digest:
            raise ImportFailure('Active content-addressed file is corrupt')
    previous = {path: path.read_bytes() if path.exists() else None for path in targets}
    installed_assets, replaced = [], []
    with tempfile.TemporaryDirectory(prefix='.image-promotion-', dir=ROOT) as temporary:
        staging = Path(temporary)
        for number, (target, content) in enumerate(targets.items()):
            (staging / str(number)).write_text(content)
        try:
            asset_directory.mkdir(parents=True, exist_ok=True)
            for digest, image in files.items():
                destination = asset_directory / (digest + '.webp')
                if not destination.exists():
                    prepared = staging / (digest + '.webp')
                    shutil.copyfile(image['source'], prepared)
                    os.replace(prepared, destination)
                    installed_assets.append(destination)
            # A new mapping is visible only after every referenced file exists.
            for number, target in enumerate(targets):
                os.replace(staging / str(number), target)
                replaced.append(target)
        except BaseException:
            for number, target in enumerate(reversed(replaced)):
                data = previous[target]
                if data is None:
                    target.unlink(missing_ok=True)
                else:
                    backup = staging / f'restore-{number}'
                    backup.write_bytes(data)
                    os.replace(backup, target)
            for path in installed_assets:
                path.unlink(missing_ok=True)
            raise


def integrate_manifest(manifest_path, candidate_path):
    """Promote only a complete, decoded and checksummed seed replacement set."""
    manifest = json.loads(manifest_path.read_text())
    validate_strict_result(manifest)
    candidates = json.loads(candidate_path.read_text())['products']
    seeds = read_seeds()
    rows = {row['product_id']: row for row in manifest['products']}
    by_id = {row['product_id']: row for row in candidates}
    if set(rows) != set(seeds) or set(by_id) != set(seeds):
        raise ImportFailure('Integration requires a replacement for every current curated seed')
    files = {}
    for product_id, row in rows.items():
        if row['status'] != 'downloaded' or not row['images']:
            raise ImportFailure(f'Missing replacement for {product_id}: {row.get("error")}')
        if row['source_product_id'] != by_id[product_id]['source_product_id']:
            raise ImportFailure('Source SKU mismatch during integration')
        for image in row['images']:
            source = (manifest_path.parent / image['local_path']).resolve()
            if not source.is_relative_to(manifest_path.parent.resolve()) or sha256(source.read_bytes()) != image['sha256']:
                raise ImportFailure('Staged image missing or checksum mismatch')
            if image.get('authorization_kind') != 'owner-provided' or image.get('scope') != 'ShopFlow assignment only':
                raise ImportFailure('Owner-provided assignment authorization must be retained')
            if image['sha256'] not in files:
                with Image.open(source) as decoded:
                    if decoded.format != 'WEBP' or decoded.size != (image['width'], image['height']):
                        raise ImportFailure('Invalid staged WebP dimensions')
                    decoded.verify()
                files[image['sha256']] = dict(image, source=source)
    products, categories, names = {}, {}, {}
    active_rows = []
    for product_id in seeds:
        row = rows[product_id]
        category = seeds[product_id]['category_id']
        images = []
        seen = set()
        for image in row['images']:
            if image['sha256'] in seen:
                continue
            seen.add(image['sha256'])
            image = {key: value for key, value in image.items() if key != 'local_path'}
            image['asset_path'] = f'assets/images/products/real/{image["sha256"]}.webp'
            images.append(image)
        products[product_id] = [image['asset_path'] for image in images]
        categories.setdefault(category, []).append(product_id)
        names[product_id] = seeds[product_id]['name']
        source_images = [
            {key: value for key, value in image.items() if key != 'local_path'}
            | {'asset_path': f'assets/images/products/real/{image["sha256"]}.webp'}
            for image in row['images']]
        active_rows.append(dict(row, seed_name=names[product_id], category_id=category,
                                images=images, source_images=source_images))
    def literal(value):
        return json.dumps(value, ensure_ascii=False).replace('$', '\\$')
    lines = ['// Generated by tool/import_product_images.py from validated real Liateam assets.',
             '// Authorization is owner-provided for this assignment, not a verified public license.',
             'const realProductImagePaths = <String, List<String>>{']
    lines += [f'  {literal(key)}: {literal(value)},' for key, value in products.items()]
    lines += ['};', '', 'const realCategoryDonorIds = <String, List<String>>{']
    lines += [f'  {literal(key)}: {literal(value)},' for key, value in categories.items()]
    lines += ['};', '', 'const realImageDonorNames = <String, String>{']
    lines += [f'  {literal(key)}: {literal(value)},' for key, value in names.items()]
    lines += ['};', '']
    mapping_text = '\n'.join(lines)
    file_records = [{key: value for key, value in image.items() if key not in ('source', 'local_path')}
                    | {'asset_path': f'assets/images/products/real/{digest}.webp'}
                    for digest, image in sorted(files.items())]
    result = dict(schema_version=2, authorization_kind='owner-provided',
        authorization_record='docs/LIATEAM_IMAGE_AUTHORIZATION.md', independently_verified_public_license=False,
        curated_product_count=len(products), image_file_count=len(files),
        downloaded_source_count=len({image['source_url'] for row in active_rows for image in row['source_images']}),
        total_asset_bytes=sum(image['bytes'] for image in files.values()),
        failed_image_count=manifest.get('failed_image_count', 0), products=active_rows, files=file_records)
    result = normalize_manifest(result)
    promote_image_files(files, mapping_text, json.dumps(result, ensure_ascii=False, indent=2) + '\n')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--candidates', type=Path, default=ROOT / 'tool/liateam_image_candidates.json')
    parser.add_argument('--output', type=Path)
    parser.add_argument('--permissions', type=Path)
    parser.add_argument('--download', action='store_true')
    parser.add_argument('--strict', action='store_true', help='Fail if any product or gallery image fails')
    parser.add_argument('--discover', action='store_true')
    parser.add_argument('--integrate', type=Path)
    parser.add_argument('--bulk-review', type=Path)
    parser.add_argument('--interval', type=float, default=2.0)
    parser.add_argument('--workers', type=int, default=1)
    args = parser.parse_args()
    if args.output is None and args.integrate is None:
        parser.error('--output is required unless --integrate is used')
    try:
        if args.strict and not args.download and not args.integrate:
            raise ImportFailure('--strict requires --download')
        if args.integrate:
            result = integrate_manifest(args.integrate, args.candidates)
            print(json.dumps({key: result[key] for key in ('curated_product_count', 'image_file_count', 'total_asset_bytes')}))
            return 0
        if args.discover:
            if args.download:
                raise ImportFailure('Discovery is metadata-only')
            result = discover_candidates(DownloadClient(['liateam.ir'], interval=args.interval), read_seeds())
            args.output.mkdir(parents=True, exist_ok=True)
            destination = args.output / 'discovery.json'
            if destination.exists():
                raise ImportFailure('Discovery output already exists')
            destination.write_text(json.dumps(result, ensure_ascii=False, indent=2) + '\n')
            print(f"Matched {len(result['products'])}; unmatched {len(result['unmatched'])}")
            return 0 if not result['unmatched'] else 2
        config = json.loads(args.candidates.read_text())
        permissions = json.loads(args.permissions.read_text()) if args.permissions else {}
        manifest = run_import(config, read_seeds(), args.output,
            DownloadClient(config['allowed_hosts'], interval=args.interval), permissions,
            args.permissions.parent if args.permissions else args.output, args.download, args.bulk_review, args.workers)
        if args.strict:
            validate_strict_result(manifest)
        print(json.dumps({key: manifest[key] for key in ('matched_count', 'downloaded_product_count', 'distinct_files')}))
        return 0 if manifest['downloaded_product_count'] == len(config['products']) else 2
    except (ImportFailure, OSError, ValueError, KeyError) as error:
        print(f'Import blocked: {error}')
        return 2


if __name__ == '__main__':
    raise SystemExit(main())
