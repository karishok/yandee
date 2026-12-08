# Yandee public site — design

## Purpose

A small public website for the Yandee game (iOS and Android), hosted at `yandee-app.ru`. The site provides a public product page with App Store and RuStore links (no Google Play until the app is published there) and a stable privacy-policy URL (`/terms`).

## Audience and success criteria

- Primary audience: parents choosing a calm learning game for young children.
- The home page should explain the product in seconds on a phone.
- The legal page must clearly state the app's data practices.
- The site must be responsive, accessible, and served from `yandee-app.ru`.

## Scope

### Routes

| Route | Purpose |
| --- | --- |
| `/` | Product introduction for Yandee. |
| `/terms` | Combined Terms of Use and Privacy Policy. |

### Home page

- Header: app icon, Yandee wordmark, section anchors and a link to the conditions page.
- Hero with the headline "Yandee — маленькая игра для больших открытий", a parent-facing description that opens with «Говорящие карточки» (the App Store subtitle), store buttons and two real app screenshots in phone frames.
- Store links: App Store `https://apps.apple.com/app/yandee/id6817918076` (storefront-neutral) and RuStore `https://www.rustore.ru/catalog/app/com.yandee.yandee`. Google Play is not linked: the app is not published there yet.
- "Четыре способа играть": Explore, Find, «Кто это?» and «Фонарик», each with a screenshot. The screenshots (`dist/assets/shots/`, 600×1299) are rendered from the app's own widgets in a Flutter widget test at 393×852 pt, ×3, Roboto font; they are not simulator captures.
- "Десять знакомых мест": the ten scenes (more than 100 words), using the in-app illustrations.
- "Цвета и формы": «Монстрики» (11 colours) and «Фигурки» (10 shapes).
- "Родителям": no ads or purchases, no sign-up or tracking (only anonymous usage counters, which a parent can turn off), works offline, the parents menu (play timer, app-pinning hint).
- Never mention the realistic («как в жизни») pictures: they were removed in 1.4.1.
- Download band repeating the store buttons; footer with the contact email and a link to `/terms`.

### Conditions and privacy page

- Introductory scope: the game is intended for young children and is used with parental supervision.
- Usage terms: ordinary personal, non-commercial use; no reverse engineering or misuse of the app.
- Privacy section: no accounts, advertising, in-app purchases, third-party analytics, device permissions, or personal-data transmission.
- «Анонимная статистика» (`#stats`, from app 1.5): per-day counters of what was opened and tapped, no identifiers, sent once a day to our own server at yandee-app.ru (which keeps no IPs), can be turned off in the parents menu. See `docs/usage_stats.md`.
- Separate sections for children, the app stores' own data processing, and the website itself (static, no cookies or counters; standard server logs).
- Contact email: `babaliants@gmail.com`.
- A visible effective date (update it whenever the text changes) and a short English summary for the App Store listing.

## Visual direction

"Warm child-friendly discovery", matched to the app itself: cream background, warm brown text, the orange of the raccoon icon as the accent, soft mint/sky/yellow cards, rounded shapes, generous mobile spacing, and large readable text. Imagery comes from the app (icon, screenshots, scene illustrations); the favicon is the app icon. No web fonts, scripts or animation beyond hover states.

## Technical approach

- Static two-route site with no analytics, storage, authentication, or forms. (The app's anonymous counters go to a separate small service on the same VPS, `server/stats/`, not to the site.)
- Semantic HTML and responsive CSS.
- Metadata and favicon included from the first implementation.
- `dist/` is served as-is by Nginx on the VPS behind `yandee-app.ru`.

## Acceptance checks

1. Both routes render on mobile and desktop without horizontal scrolling.
2. The home page communicates the game's audience and three key benefits without relying on images.
3. `/terms` states all confirmed privacy facts exactly: no personal-data collection, ads, accounts, purchases or third-party analytics; exactly what the anonymous counters send and how to turn them off; and gives a working contact email.
4. Navigation between the two pages works with keyboard and touch.
5. `npm test` passes and both store links open the correct listings.

