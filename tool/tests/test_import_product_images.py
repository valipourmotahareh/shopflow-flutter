"""Offline importer tests; existing local bytes are fixtures, not real downloads.

No images are generated and no network requests are made by this test suite.
"""
import copy
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
import urllib.error

MODULE_PATH = Path(__file__).resolve().parents[1] / 'import_product_images.py'
spec = importlib.util.spec_from_file_location('product_importer', MODULE_PATH)
importer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(importer)


class FixtureClient:
    def __init__(self, entries):
        self.entries = entries
        self.calls = []

    def get(self, url, limit=importer.MAX_IMAGE_BYTES):
        self.calls.append(url)
        return self.entries[url]


class Clock:
    def __init__(self):
        self.value = 0
        self.sleeps = []

    def now(self):
        return self.value

    def sleep(self, duration):
        self.sleeps.append(duration)
        self.value += duration


class Response(io.BytesIO):
    def __init__(self, url, data=b'ok', content_type='text/plain', **headers):
        super().__init__(data)
        self.url = url
        self.headers = {'Content-Type': content_type, **headers}

    def geturl(self):
        return self.url


class Opener:
    def __init__(self, replies, clock):
        self.replies, self.clock, self.calls = list(replies), clock, []

    def open(self, request, timeout):
        self.calls.append((request.full_url, timeout, self.clock.now()))
        reply = self.replies.pop(0)
        if isinstance(reply, Exception):
            raise reply
        return reply


class ImporterTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.directory = Path(self.temp.name)
        self.addCleanup(self.temp.cleanup)
        self.config = json.loads((importer.ROOT / 'tool/liateam_image_candidates.json').read_text())
        self.seeds = importer.read_seeds()
        # Reuse existing bytes only to test the decoder, file storage and transport.
        # These fixtures must never be counted as acquired real product images.
        active = json.loads((importer.ROOT / 'tool/product_image_manifest.json').read_text())
        fixture = min(active['files'], key=lambda image: (image['width'] * image['height'], image['bytes']))
        self.fixture = (importer.ROOT / fixture['asset_path']).read_bytes()
        with importer.Image.open(io.BytesIO(self.fixture)) as image:
            self.fixture_size = image.size
        self.entries = {}
        self.grants = {}
        evidence = self.directory / 'test-permission.txt'
        evidence.write_text('TEST ONLY: not an actual product image permission')
        for index, candidate in enumerate(self.config['products']):
            image = f'https://s3.liateam.ir/test-photo-{index}.webp'
            candidate['image_urls'] = [image]
            html = (f'<html><meta property="og:image" content="{image}">'
                    f'<h1>{candidate["source_title"]}</h1>'
                    f'<p>{candidate["required_text"][0]}</p></html>')
            self.entries[candidate['product_url']] = (html.encode(), 'text/html')
            self.entries[image] = (self.fixture, 'image/webp')
            self.grants[candidate['product_id']] = {
                'status': 'approved', 'license': 'LicenseRef-TestFixtureOnly',
                'attribution': 'Test fixture only', 'reviewed_by': 'unit test',
                'evidence_path': evidence.name, 'evidence_sha256': importer.sha256(evidence.read_bytes()),
                'redistribution': True, 'derivatives': True, 'image_urls': [image],
            }
        self.client = FixtureClient(self.entries)

    def run_pilot(self, **kwargs):
        return importer.run_import(self.config, self.seeds, self.directory / 'staging', self.client,
                                   self.grants, self.directory, **kwargs)

    def test_inventory_preserves_201_seed_ids_and_exact_variant_titles(self):
        self.assertEqual(len(self.seeds), 201)
        self.assertEqual([row['source_product_id'] for row in self.config['products']], [549, 550, 551, 570, 569])
        for candidate in self.config['products']:
            title, urls = importer.match_product(candidate, self.entries[candidate['product_url']][0].decode(), self.seeds)
            self.assertEqual(title, candidate['source_title'])
            self.assertEqual(urls, candidate['image_urls'])
        self.assertEqual(importer.normalize('قهوه‌اي ۵'), importer.normalize('قهوه ای 5'))

    def test_metadata_only_pilot_matches_five_without_any_image_requests(self):
        report = self.run_pilot()
        self.assertEqual(report['matched_count'], 5)
        self.assertEqual(report['downloaded_product_count'], 0)
        self.assertEqual(len(self.client.calls), 5)
        self.assertEqual(list((self.directory / 'staging').glob('images/*')), [])

    def test_missing_permission_never_requests_image_bytes(self):
        self.grants.clear()
        report = self.run_pilot(download=True)
        self.assertEqual(report['matched_count'], 5)
        self.assertEqual(report['downloaded_product_count'], 0)
        self.assertTrue(all('permission' in row['error'] for row in report['products']))
        self.assertEqual(len(self.client.calls), 5)

    def test_five_fixture_downloads_are_valid_deduplicated_and_have_provenance(self):
        report = self.run_pilot(download=True)
        self.assertEqual(report['downloaded_product_count'], 5)
        self.assertEqual(report['distinct_files'], 1)
        self.assertEqual(len(list((self.directory / 'staging/images').glob('*.webp'))), 1)
        for row in report['products']:
            record = row['images'][0]
            local = self.directory / 'staging' / record['local_path']
            self.assertEqual(importer.sha256(local.read_bytes()), record['sha256'])
            for key in ('source_url', 'source_sha256', 'pixel_sha256', 'attribution', 'license', 'evidence_sha256'):
                self.assertTrue(record[key])
            self.assertEqual((record['width'], record['height']), self.fixture_size)
            self.assertEqual(row['gallery'], {'distinct_images': 1, 'meets_100_to_300': False})

    def test_repeated_references_are_not_counted_as_distinct_gallery_images(self):
        candidate = self.config['products'][0]
        candidate['image_urls'] *= 100
        report = self.run_pilot(download=True)
        self.assertEqual(report['products'][0]['gallery']['distinct_images'], 1)
        self.assertFalse(report['products'][0]['gallery']['meets_100_to_300'])

    def test_changed_shade_and_volume_fail_exact_matching(self):
        for replacement in ('wrong shade', self.config['products'][0]['required_text'][0]):
            config = copy.deepcopy(self.config)
            candidate = config['products'][0]
            if replacement == 'wrong shade':
                candidate['source_title'] = 'خط چشم آبی سرژه (ROYAL BLUE)'
            else:
                candidate['required_text'] = ['75 میلی‌لیتر']
            page = self.entries[candidate['product_url']][0].decode()
            with self.assertRaises(importer.ImportFailure):
                importer.match_product(candidate, page, self.seeds)

    def test_mismatched_local_id_or_seed_name_rejected_before_network(self):
        for field, value in [('product_id', 'unknown'), ('seed_name', 'unrelated product')]:
            config = copy.deepcopy(self.config)
            config['products'][0][field] = value
            with self.assertRaises(importer.ImportFailure):
                importer.run_import(config, self.seeds, self.directory / 'staging', self.client)
        self.assertEqual(self.client.calls, [])

    def test_unreviewed_mapping_wrong_sku_and_unrelated_image_rejected(self):
        for field, value in [('match_review', 'pending'), ('source_product_id', 999),
                             ('image_urls', ['https://s3.liateam.ir/unrelated.webp'])]:
            candidate = copy.deepcopy(self.config['products'][0])
            candidate[field] = value
            with self.assertRaises(importer.ImportFailure):
                importer.match_product(candidate, self.entries[candidate['product_url']][0].decode(), self.seeds)

    def test_permission_evidence_and_scope_are_required(self):
        candidate = self.config['products'][0]
        image = candidate['image_urls'][0]
        for field, value in [('status', 'pending'), ('derivatives', False), ('redistribution', False),
                             ('license', 'unknown'), ('evidence_sha256', 'changed'), ('image_urls', [])]:
            grants = copy.deepcopy(self.grants)
            grants[candidate['product_id']][field] = value
            with self.assertRaises(importer.ImportFailure):
                importer.check_permission(candidate['product_id'], image, grants, self.directory)

    def test_corrupt_and_nonimage_responses_are_rejected(self):
        with self.assertRaises(importer.ImportFailure):
            importer.optimize_image(b'<html>not an image</html>')
        with self.assertRaises(importer.ImportFailure):
            importer.optimize_image(self.fixture[:20])
        with self.assertRaises(importer.ImportFailure):
            importer.optimize_image(b'')
        candidate = self.config['products'][0]
        self.entries[candidate['image_urls'][0]] = (self.fixture, 'text/html')
        report = self.run_pilot(download=True)
        self.assertEqual(report['downloaded_product_count'], 4)
        self.assertIn('not served as an image', report['products'][0]['error'])

    def test_output_cannot_replace_active_assets_or_prior_runs(self):
        with self.assertRaises(importer.ImportFailure):
            importer.run_import(self.config, self.seeds, importer.ROOT / 'assets/images/products', self.client)
        self.run_pilot()
        before = (self.directory / 'staging/manifest.json').read_bytes()
        with self.assertRaises(importer.ImportFailure):
            self.run_pilot()
        self.assertEqual(before, (self.directory / 'staging/manifest.json').read_bytes())

    def test_bulk_requires_successful_five_product_visual_review(self):
        config = copy.deepcopy(self.config)
        config['products'] += [dict(config['products'][0], product_id='liateam-p01-06')]
        with self.assertRaises(importer.ImportFailure):
            importer.run_import(config, self.seeds, self.directory / 'staging', self.client)
        self.assertEqual(self.client.calls, [])
        report = self.run_pilot(download=True)
        pilot = self.directory / 'staging/manifest.json'
        review = self.directory / 'review.json'
        receipt = {'pilot_manifest': 'staging/manifest.json', 'pilot_manifest_sha256': importer.sha256(pilot.read_bytes()),
                   'reviewed_by': 'unit test, not a real review',
                   'visually_verified_product_ids': [row['product_id'] for row in report['products']]}
        review.write_text(json.dumps(receipt))
        importer.validate_bulk_review(review)
        receipt['visually_verified_product_ids'].pop()
        review.write_text(json.dumps(receipt))
        with self.assertRaises(importer.ImportFailure):
            importer.validate_bulk_review(review)

    def test_authorized_binary_mime_and_embedded_gallery_are_decoded(self):
        candidate = self.config['products'][0]
        candidate['include_gallery'] = True
        extra = 'https://s3.liateam.ir/lamia/public/product_group/gallery_image/photo.txt'
        html, mime = self.entries[candidate['product_url']]
        self.entries[candidate['product_url']] = (html + f'<script>"{extra}"</script>'.encode(), mime)
        self.entries[extra] = (self.fixture, 'application/octet-stream')
        self.entries[candidate['image_urls'][0]] = (self.fixture, 'application/octet-stream')
        grant = self.grants[candidate['product_id']]
        grant.update(authorization_kind='owner-provided', scope='ShopFlow assignment only',
                     product_url=candidate['product_url'], include_matched_product_gallery=True)
        report = self.run_pilot(download=True)
        self.assertEqual(report['downloaded_product_count'], 5)
        self.assertEqual(len(report['products'][0]['images']), 2)
        self.assertEqual(report['products'][0]['images'][1]['source_content_type'], 'application/octet-stream')
        self.assertEqual(report['distinct_files'], 1)

    def test_owner_scope_is_specific_to_the_matched_product_page_and_cdn(self):
        candidate = self.config['products'][0]
        grant = self.grants[candidate['product_id']]
        grant.update(authorization_kind='owner-provided', scope='ShopFlow assignment only',
                     product_url=candidate['product_url'], include_matched_product_gallery=True)
        gallery = 'https://s3.liateam.ir/lamia/public/product_group/gallery_image/extra.png'
        importer.check_permission(candidate['product_id'], gallery, self.grants, self.directory, candidate['product_url'])
        for url, page in [(gallery, 'https://liateam.ir/products/999'),
                          ('https://s3.liateam.ir/other/image.png', candidate['product_url'])]:
            with self.assertRaises(importer.ImportFailure):
                importer.check_permission(candidate['product_id'], url, self.grants, self.directory, page)

    def test_bounded_workers_keep_order_and_do_not_duplicate_files(self):
        report = self.run_pilot(download=True, workers=4)
        self.assertEqual(report['downloaded_product_count'], 5)
        self.assertEqual([row['product_id'] for row in report['products']],
                         [row['product_id'] for row in self.config['products']])
        self.assertEqual(report['distinct_files'], 1)
        self.assertEqual(len(list((self.directory / 'staging/images').glob('*.webp'))), 1)
        with self.assertRaises(importer.ImportFailure):
            importer.run_import(self.config, self.seeds, self.directory / 'other', self.client, workers=5)

    def test_discovery_normalization_keeps_decimal_size_and_shade_identity(self):
        self.assertNotEqual(importer.identity_key('عطر ۷٫۵ میل'), importer.identity_key('عطر ۷۵ میل'))
        self.assertNotEqual(importer.identity_key('خط چشم BLACK ۵ میل'), importer.identity_key('خط چشم BROWN ۵ میل'))
        self.assertEqual(importer.identity_key('کرم سه‌گانه ۵ میل'), importer.identity_key('کرم سه گانه 5 میل'))
        parser = importer.CatalogLinks()
        parser.feed('<a href="/products/549"><style>.not-name{}</style>خط چشم BLACK 5 میل 1,177,000 تومان</a>')
        self.assertEqual(parser.links, [('/products/549', 'خط چشم BLACK 5 میل')])

    def test_integration_refuses_an_incomplete_replacement_before_touching_assets(self):
        self.run_pilot(download=True)
        with self.assertRaises(importer.ImportFailure):
            importer.integrate_manifest(self.directory / 'staging/manifest.json',
                                        importer.ROOT / 'tool/liateam_image_candidates.json')


    def test_complete_promotion_validates_checksums_before_copying_and_writes_single_assets(self):
        for grant in self.grants.values():
            grant.update(authorization_kind='owner-provided', scope='ShopFlow assignment only')
        report = self.run_pilot(download=True)
        manifest_path = self.directory / 'staging/manifest.json'
        root = self.directory / 'project'
        (root / 'lib/features/catalog/data/sources').mkdir(parents=True)
        (root / 'tool').mkdir()
        candidate_path = importer.ROOT / 'tool/liateam_image_candidates.json'
        selected = {row['product_id']: self.seeds[row['product_id']] for row in self.config['products']}
        blob = self.directory / 'staging' / report['products'][0]['images'][0]['local_path']
        original = blob.read_bytes()
        with patch.object(importer, 'ROOT', root), patch.object(importer, 'read_seeds', return_value=selected):
            blob.write_bytes(b'corrupt')
            with self.assertRaises(importer.ImportFailure):
                importer.integrate_manifest(manifest_path, candidate_path)
            self.assertFalse((root / 'assets').exists())
            blob.write_bytes(original)
            result = importer.integrate_manifest(manifest_path, candidate_path)
            self.assertEqual(result['curated_product_count'], 5)
            self.assertEqual(result['image_file_count'], 1)
            self.assertEqual(result['downloaded_source_count'], 5)
            self.assertEqual(sum(len(row['source_urls']) for row in result['products']), 5)
            self.assertEqual(len(list((root / 'assets/images/products/real').glob('*.webp'))), 1)
            self.assertTrue((root / 'lib/features/catalog/data/sources/real_product_images.dart').exists())
            self.assertFalse(result['independently_verified_public_license'])
            self.assertTrue(all(row['images'][0] in {f['sha256'] for f in result['files']} for row in result['products']))

    def test_strict_cli_rejects_a_partial_gallery_even_with_all_products_downloaded(self):
        partial = dict(failed_image_count=1, products=[dict(status='downloaded', images=[{}])])
        with patch.object(importer, 'run_import', return_value=partial), patch('sys.argv', [
            'import_product_images.py', '--download', '--strict', '--output', str(self.directory / 'partial')]):
            self.assertEqual(importer.main(), 2)
        with self.assertRaises(importer.ImportFailure):
            importer.validate_strict_result(dict(failed_image_count=0, products=[
                dict(status='downloaded', images=[{}], failed_images=[{'error': 'timeout'}])]))

    def test_metadata_promotion_failure_restores_old_mapping_and_manifest_and_removes_only_new_assets(self):
        import os
        for grant in self.grants.values():
            grant.update(authorization_kind='owner-provided', scope='ShopFlow assignment only')
        self.run_pilot(download=True)
        root = self.directory / 'project'
        mapping = root / 'lib/features/catalog/data/sources/real_product_images.dart'
        manifest = root / 'tool/product_image_manifest.json'
        mapping.parent.mkdir(parents=True)
        manifest.parent.mkdir()
        mapping.write_text('previous mapping')
        manifest.write_text('previous manifest')
        assets = root / 'assets/images/products/real'
        assets.mkdir(parents=True)
        retained = assets / 'existing.webp'
        retained.write_bytes(self.fixture)
        candidate_path = importer.ROOT / 'tool/liateam_image_candidates.json'
        selected = {row['product_id']: self.seeds[row['product_id']] for row in self.config['products']}
        actual_replace = os.replace
        def fail_manifest_once(source, target):
            if Path(target) == manifest and Path(source).name == '1':
                raise OSError('injected metadata promotion failure')
            return actual_replace(source, target)
        with patch.object(importer, 'ROOT', root), patch.object(importer, 'read_seeds', return_value=selected), patch('os.replace', side_effect=fail_manifest_once):
            with self.assertRaises(OSError):
                importer.integrate_manifest(self.directory / 'staging/manifest.json', candidate_path)
        self.assertEqual(mapping.read_text(), 'previous mapping')
        self.assertEqual(manifest.read_text(), 'previous manifest')
        self.assertEqual(list(assets.iterdir()), [retained])
        self.assertEqual(retained.read_bytes(), self.fixture)


class LocalAssetManifestTests(unittest.TestCase):
    def test_all_active_asset_checksums_provenance_and_authorization_evidence(self):
        manifest = json.loads((importer.ROOT / 'tool/product_image_manifest.json').read_text())
        self.assertEqual(manifest['schema_version'], 3)
        files = {image['sha256']: image for image in manifest['files']}
        self.assertEqual(len(files), 733)
        for digest, image in files.items():
            data = (importer.ROOT / image['asset_path']).read_bytes()
            self.assertEqual(importer.sha256(data), digest)
            self.assertEqual(Path(image['asset_path']).stem, digest)
            self.assertEqual(len(data), image['bytes'])
        grants = json.loads((importer.ROOT / 'docs/liateam_image_permissions.json').read_text())
        self.assertEqual(len(manifest['sources']), manifest['downloaded_source_count'])
        for row in manifest['products']:
            self.assertTrue(set(row['images']).issubset(files))
            grant = grants[row['product_id']]
            evidence = (importer.ROOT / 'docs' / grant['evidence_path']).read_bytes()
            self.assertEqual(importer.sha256(evidence), grant['evidence_sha256'])
            for url in row['source_urls']:
                source = manifest['sources'][url]
                authorization = manifest['authorizations'][source['authorization_id']]
                self.assertEqual(authorization['evidence_sha256'], grant['evidence_sha256'])
                self.assertEqual(authorization['authorization_kind'], 'owner-provided')
                self.assertIn(source['sha256'], files)
                self.assertEqual(len(source['source_sha256']), 64)




class NetworkPolicyTests(unittest.TestCase):
    def client(self, replies, **kwargs):
        clock = Clock()
        opener = Opener(replies, clock)
        return importer.DownloadClient(['liateam.ir'], opener=opener, sleep=clock.sleep, clock=clock.now, **kwargs), opener

    def test_rate_limit_timeout_and_robots_are_applied(self):
        url = 'https://liateam.ir/products/549'
        client, opener = self.client([Response('https://liateam.ir/robots.txt', b'User-agent: *\nAllow: /'), Response(url)])
        client.get(url)
        self.assertEqual([call[2] for call in opener.calls], [0, 2])
        self.assertEqual([call[1] for call in opener.calls], [15, 15])

    def test_robots_denial_and_failed_policy_are_fail_closed(self):
        for policy in [Response('https://liateam.ir/robots.txt', b'User-agent: *\nDisallow: /products'),
                       Response('https://liateam.ir/robots.txt', b'<html>not robots</html>', 'text/html')]:
            client, opener = self.client([policy])
            with self.assertRaises(importer.ImportFailure):
                client.get('https://liateam.ir/products/549')
            self.assertEqual(len(opener.calls), 1)

    def test_url_allowlist_rejects_credentials_http_and_unreviewed_hosts(self):
        client, opener = self.client([])
        for url in ['http://liateam.ir/a', 'https://unreviewed.example/a', 'https://user@liateam.ir/a',
                    'https://liateam.ir:8080/a', 'https://liateam.ir/a#fragment']:
            with self.assertRaises(importer.ImportFailure):
                client.get(url)
        self.assertEqual(opener.calls, [])

    def test_transient_failure_retries_are_bounded(self):
        url = 'https://liateam.ir/robots.txt'
        client, opener = self.client([urllib.error.URLError('timeout')] * 3)
        with self.assertRaises(urllib.error.URLError):
            client.get('https://liateam.ir/products/549')
        self.assertEqual(len(opener.calls), 3)
        for first, second in zip(opener.calls, opener.calls[1:]):
            self.assertGreaterEqual(second[2] - first[2], 2)

    def test_image_403_and_redirects_are_not_retried(self):
        url = 'https://liateam.ir/products/549'
        for code in (403, 302):
            error = urllib.error.HTTPError(url, code, 'denied', {}, None)
            client, opener = self.client([Response('https://liateam.ir/robots.txt', b'User-agent: *\nAllow: /'), error])
            with self.assertRaises(urllib.error.HTTPError):
                client.get(url)
            self.assertEqual(len(opener.calls), 2)

    def test_unavailable_robots_403_does_not_override_actual_resource_permissions(self):
        error = urllib.error.HTTPError('https://liateam.ir/robots.txt', 403, 'no robots object', {}, None)
        client, opener = self.client([error, Response('https://liateam.ir/products/549')])
        data, _ = client.get('https://liateam.ir/products/549')
        self.assertEqual(data, b'ok')
        self.assertEqual(len(opener.calls), 2)

    def test_retry_after_and_crawl_delay_never_cause_unbounded_waits(self):
        url = 'https://liateam.ir/robots.txt'
        error = urllib.error.HTTPError(url, 429, 'rate limited', {'Retry-After': '120'}, None)
        client, opener = self.client([error])
        with self.assertRaises(importer.ImportFailure):
            client.get('https://liateam.ir/products/549')
        self.assertEqual(len(opener.calls), 1)
        client, opener = self.client([Response(url, b'User-agent: *\nCrawl-delay: 120')])
        with self.assertRaises(importer.ImportFailure):
            client.get('https://liateam.ir/products/549')
        self.assertEqual(len(opener.calls), 1)

    def test_temporary_http_error_recovers_with_polite_retry(self):
        url = 'https://liateam.ir/robots.txt'
        error = urllib.error.HTTPError(url, 503, 'busy', {'Retry-After': '3'}, None)
        client, opener = self.client([error, Response(url, b'User-agent: *\nAllow: /'),
                                      Response('https://liateam.ir/products/549')])
        client.get('https://liateam.ir/products/549')
        self.assertEqual(len(opener.calls), 3)
        self.assertGreaterEqual(opener.calls[1][2] - opener.calls[0][2], 3)

    def test_response_size_and_configuration_are_bounded(self):
        client, _ = self.client([Response('https://liateam.ir/robots.txt', b'x' * (256 * 1024 + 1))])
        with self.assertRaises(importer.ImportFailure):
            client.get('https://liateam.ir/products/549')
        for options in [{'interval': 0}, {'timeout': 0}, {'timeout': 61}, {'retries': 4}]:
            with self.assertRaises(importer.ImportFailure):
                self.client([], **options)


if __name__ == '__main__':
    unittest.main()
