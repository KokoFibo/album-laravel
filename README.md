# Album — Laravel + Vue (Inertia) + MySQL + Cloudflare R2

Rewrite of the private photo album. The look and feel is a 1:1 port of the old Astro app: Outfit font, the same
colors, layout, text-glyph icons (☰ ✕ ♡ ♥ ⤓ ⋯), wording, sidebar, hamburger menu on phones/tablets, masonry grid,
lightbox, album hero, admin screens and the plain e-mail template. Every screen (login, forgot/reset password,
invitation page, toasts, confirm dialogs, modals) is custom. No Breeze/Jetstream, no PrimeVue, no UI kit.

## Install

Needs PHP 8.3+, Composer, Node 20+, MySQL 8.

    bash setup.sh ../album        # creates a fresh Laravel app and copies this code over it
    cd ../album
    # create an empty MySQL database called "album", then edit .env (copied from .env.example: DB_*, R2_*, MAIL_*)
    php artisan migrate --seed
    npm run dev                   # terminal 1
    php artisan serve             # terminal 2

Seeded super admin: **anton** / **kokonacci@gmail.com** / password **12345678**. Change it on the Profile page after the first sign-in.

## .env

    APP_URL=https://flickr.kokofiobo.com
    R2_ACCOUNT_ID=...
    R2_ACCESS_KEY_ID=...
    R2_SECRET_ACCESS_KEY=...
    R2_BUCKET=album-photos
    MAIL_MAILER=smtp   MAIL_HOST=...   MAIL_PORT=587   MAIL_USERNAME=...   MAIL_PASSWORD=...
    MAIL_FROM_ADDRESS=...   MAIL_FROM_NAME="Album"

With `MAIL_MAILER=log` (the default) e-mails are only written to storage/logs. The invitation screen always shows the link too.

## R2 bucket CORS (required: the browser uploads straight to R2)

    [{
      "AllowedOrigins": ["https://flickr.kokofiobo.com", "http://localhost:8000", "http://localhost:5173"],
      "AllowedMethods": ["PUT", "GET", "HEAD"],
      "AllowedHeaders": ["*"],
      "ExposeHeaders": ["ETag"],
      "MaxAgeSeconds": 3600
    }]

The bucket stays **private**. The browser only gets signed URLs.

## Why photos load fast and stay sharp

* Every photo is resized **in the browser** before upload into 640 / 1280 / 2560 px copies (WebP, JPEG on Safari) plus a 24 px blurred placeholder. The untouched original is stored too.
* Grid uses `srcset`, so a phone downloads the 640 px copy (about 40–70 KB), a tablet viewer the 1280 px copy, a big screen the 2560 px copy.
* Signed URLs are made from a fixed time window, so the same URL is returned for hours and the browser **caches** images instead of downloading them again.
* Stable masonry (sizes known up front), lazy loading, fade-in over the blurred placeholder, neighbours preloaded in the viewer.
* Upload goes browser -> R2 directly (presigned PUT); PHP never carries the image bytes.

## Decisions worth knowing

* Owner downloads the **original**. Members and guests who are allowed to download get the 2560 px copy, which carries no metadata (so no GPS leaks). Say so if you want originals for members too.
* Authorization lives in the controllers and models (Postgres row level security does not exist in MySQL). Admin screens only read totals.
* Guest links: token after `#`, stored as SHA-256, valid exactly 1 hour, image URLs expire with the link.
* Trash keeps photos 30 days; `php artisan album:cleanup` runs daily at 03:00 (add the cron line `* * * * * cd /path && php artisan schedule:run`).
* Minimum password length is 8.

## Production

    composer install --no-dev -o && npm ci && npm run build
    php artisan migrate --force && php artisan config:cache && php artisan route:cache
    # serve /public with Nginx or Caddy + php-fpm, behind HTTPS

## Not done / not tested yet

This code was written without a PHP runtime available, so it has **not been run**. Expect to fix a few small errors on first run.
Not included: automated tests, bucket backups (use `rclone sync` to a second bucket), and importing data from the old Postgres version.
