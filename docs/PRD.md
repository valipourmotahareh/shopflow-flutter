# ShopFlow — Product Requirements Document

**Version:** 0.1  
**Status:** Draft — requirements extracted; open questions unresolved  
**Platforms:** Android and iOS (Flutter)  
**Source:** *Flutter Developer Technical Assignment*, 7 pages  
**Scope:** Hiring assignment; in-app demo data and services

## 1. Product overview

ShopFlow is a mobile product-catalog application. Users can browse and discover products, inspect product information and images, maintain favorites and a cart, use a demo account, and reach relevant screens through notifications and incoming links.

The assignment requires **mock data and services provided within the project**; no real backend or external API is required. It does **not** request checkout, payment, or order submission.

## 2. Product goals

- Deliver a coherent, usable Android/iOS Flutter experience that demonstrates the requested flows.
- Support a catalog of **more than 10,000 products** and **20 products per page**.
- Make product discovery effective through search, combined filters, and sorting.
- Preserve favorites, cart contents, and account session across app restarts.
- Demonstrate navigation from notifications and incoming links.
- Implement Firebase-related event tracking and error-reporting capabilities without requiring real Firebase Console credentials.

## 3. Functional requirements and acceptance criteria

### FR-01 — Product catalog

**Required:** Show product name, primary image, price, category, and stock status; support a catalog containing **more than 10,000 products**, delivered in pages of **20**; allow continuous browsing without an arbitrary list limit; open product details on selection.

**Acceptance:** A user can navigate through successive 20-item pages and reach available products beyond the initial page. Each visible entry shows the specified fields, and selecting it opens the corresponding product.

### FR-02 — Search, filters, and sorting

**Required:** Search by product name; filter by category and price range; sort by price or creation date; combine filters and remove applied filters.

**Acceptance:** Results respect the selected criteria together; clearing criteria restores the corresponding results. Browsing after a search/filter/sort change follows the new result set rather than appending unrelated earlier results.

**Unresolved:** Default sort direction, case sensitivity, and the exact price-range UI are not specified.

### FR-03 — Product details and gallery

**Required:** Display full name/description, price, category, stock, specifications, and product images. A product may have **100–300 images**; metadata for all images is provided together with that product's information. Users can browse all images, move between them, view an enlarged version, and add the product to favorites or cart.

**Acceptance:** Product information and gallery are accessible; navigation among the available images and enlarged viewing work; add-to-favorites and add-to-cart actions operate on the selected product.

**Approved demo decision (TASK 28):** Three explicitly labeled synthetic benchmark entries expose 100/200/300 distinct existing local files. Real product galleries preserve available 2–9 images. This does not establish 100–300 photographs of every real product. See IMAGE_PERFORMANCE.md.

### FR-04 — Favorites

**Required:** Add/remove products; view a favorites list; access favorites from multiple sections; persist favorites across app restarts.

**Acceptance:** The same product's favorite status is consistent across relevant screens and remains correct after closing and reopening the app.

### FR-05 — Shopping cart

**Required:** Add/remove products, increase/decrease quantity, list cart entries, show total item count and final amount. Quantity for a product must not exceed available stock. The total must reflect product prices and selected quantities. Persist the cart across app restarts.

**Acceptance:** The cart reflects the user's actions; attempting to exceed stock does not increase quantity beyond the limit; count and total are accurate; cart contents survive app restart.

**Unresolved:** Whether reducing quantity to zero removes the line, how out-of-stock additions are presented, and whether prices can change while an item is in the cart.

### FR-06 — Demo account

**Required:** Login, logout, view user information, keep account state after app restart, and access account-related sections. Demo user data and login flow are provided in the project.

**Acceptance:** A valid demo login exposes account information; logout updates session state; app restart restores the persisted account state as appropriate.

**Approved product decision (TASK 29):** Guest browsing/cart are public; favorites, account information and account notifications require authentication. Login is on demand; restore is immediate IO without artificial delay. See ADR-0003 for identity ownership and cancellation.

### FR-07 — Notifications and notification center

**Required:** Handle product, general, and account notifications. Selecting a product notification opens the specified product; general and account notifications navigate to the appropriate sections. Users can see received notifications in an in-app notification list.

**Acceptance:** All three notification categories can be demonstrated and route to the appropriate destinations; received demo notifications appear in the notification center.

**Approved delivery decision (TASK 30):** Dynamic local demo delivery with persisted, owner-scoped history/read status and Android/iOS system notifications. No remote push or new delivery while terminated. See [notification architecture and manual acceptance steps](NOTIFICATIONS.md) for payload, permissions and tap behavior.

### FR-08 — Incoming links

**Required:** Open relevant sections through app links, including product links that open the associated product detail screen.

**Acceptance:** Supported incoming links resolve to the intended destination rather than merely opening the home screen.

**Unresolved:** Custom URI scheme versus HTTPS app/universal links; expected destinations beyond product details.

### FR-09 — Analytics and error reporting

**Required:** Record product views, searches, additions to favorites, additions to cart, notification receipt, notification selection, and user login/logout; provide app error reporting. Firebase services are required for this area. An actual Firebase Console project or real credentials are **not** required, but the related integration must exist in the codebase.

**Acceptance:** Each named event has an observable code path and a verifiable demo/test strategy; application error-reporting integration is present. The submission clearly identifies what can and cannot be verified without real Firebase credentials.

**Unresolved:** Evaluator's expected evidence for Firebase integration without a real configured project.

### FR-10 — Demo data and services

**Required:** Provide all required data and demo services within the project: **at least 10,000 products**, complete product details, images, categories, users, favorites, cart, and notifications. Data must be sufficient to test the required features.

**Acceptance:** The delivered app runs and demonstrates each feature without depending on a real backend or external product API.

**Note:** The source says *more than 10,000* for the catalog in section 2 and *at least 10,000* in section 11. To satisfy both, plan for **10,001 or more** products, subject to later data-design decisions.

## 4. Business rules

| ID | Rule |
|---|---|
| BR-01 | A product's cart quantity must not exceed its available stock. |
| BR-02 | The displayed cart total is derived from current item prices and quantities in the demo model. |
| BR-03 | Favorites persist across application restarts. |
| BR-04 | Cart contents persist across application restarts. |
| BR-05 | Account session state persists across application restarts. |
| BR-06 | Notification and incoming-link navigation targets the corresponding product or app section. |

BR-02's phrase *current item prices in the demo model* is a working interpretation; the assignment does not define dynamic pricing.

## 5. Product quality expectations

The source requires a smooth experience, acceptable long-session performance, predictable behavior, correct data persistence, suitable handling of problems, and coherent interaction between features. **Measurable targets and validation methods belong in `NFR.md` and the test strategy**, not in this PRD.

## 6. Scope boundaries

**In scope:** FR-01–FR-10; in-app mock data/services; Android/iOS Flutter code; relevant tests; README, implementation notes, test results, significant engineering decisions, final APK.

**Not required by the assignment:** A production backend; external product API; checkout and real payment processing; order fulfillment; store administration; Trust/beauty-specific features; real Firebase project credentials.

The source names **Android and iOS** as platforms but explicitly requests an **APK** in the final submission. iOS build/signing expectations remain an open question.

## 7. Open questions and provisional delivery assumptions

| Priority | Question | Provisional assumption (not a client requirement) |
|---|---|---|
| High | What is sufficient visual data for large galleries? | Use reproducible in-project demo assets/data; document representativeness. |
| High | How is Firebase evaluated without credentials? | Implement an integration boundary and verifiable code paths; document unverified live behavior. |
| High | Which notification delivery mechanism is required? | Demonstrate all required categories and navigation, with the mechanism documented explicitly. |
| High | Which link formats are expected? | Select and document one supported, testable format; do not promise unsupported formats. |
| Medium | What is the demo login contract? | Provide explicit demo users and deterministic success/failure behavior. |
| Medium | What happens when cart quantity reaches zero? | Define a consistent, tested behavior before implementation. |
| Medium | Is a signed iOS binary expected? | Deliver cross-platform source; prioritize the explicitly requested APK unless clarified. |

These assumptions must be validated or recorded as final design choices before the affected features are implemented.

## 8. Deliverables

1. Complete source code in a Git repository.
2. Final APK built from that source.
3. README with setup/run instructions.
4. In-project demo data and necessary assets.
5. Documentation of implemented features.
6. Report of tests actually executed, with results and limitations.
7. Explanation of significant technical decisions.

## 9. Completion criteria

A feature is reported as complete only when its implemented behavior matches its acceptance criteria and relevant checks have been performed. Any unavailable platform verification, incomplete feature, or known limitation must be reported explicitly. The project must not claim passing tests or functioning Firebase production connectivity without evidence.

---

**Document status:** Draft for engineering review. The assignment is the source of truth; this document makes explicit interpretations and testable criteria without silently converting assumptions into requirements.

## TASK 29 — Approved product policy

These are approved product decisions beyond the original assignment's unspecified
access policy: public Catalog/Query/Details/Gallery/Cart and product/general
notifications; authenticated favorites mutation/list, account information and
recipient-specific account notifications. One app-scoped session restores on startup;
login is never forced for browsing. A cancelled/failed login cannot resume a favorite
mutation. Successful on-demand login resumes the captured add once, preserving context.

Favorites persist by user ID; logout clears active membership but retains stored
account data. Unowned legacy favorites are not assigned to a user automatically.
Cart belongs to the device installation and remains the same across guest/login/logout
and restart, with no merge or clear. NavigationBar has Catalog/Favorites/Cart/Account;
query and scroll survive tab changes. Matching total comes from the full filtered
repository result and is displayed separately from loaded items. Details/inbox use
the same Navigator. See ADR-0003 and APP_PERFORMANCE.md for acceptance and evidence limits.
