#!/usr/bin/env bash
# Usage (Git Bash / Linux / macOS):  bash setup.sh [target-folder]   (default: ../album)
# Needs: PHP 8.3+, Composer, Node 20+, a MySQL database you can reach.
set -euo pipefail
SRC="$(cd "$(dirname "$0")" && pwd)"
TARGET="${1:-$SRC/../album}"

echo "==> Creating a fresh Laravel project in $TARGET"
composer create-project laravel/laravel "$TARGET"
cd "$TARGET"

echo "==> PHP packages"
composer require inertiajs/inertia-laravel league/flysystem-aws-s3-v3 "^3.0" --no-interaction

echo "==> JS packages"
npm install vue @inertiajs/vue3 @vitejs/plugin-vue exifr

echo "==> Copying the album code over the skeleton"
rm -f resources/views/welcome.blade.php resources/js/bootstrap.js tests/Feature/ExampleTest.php tests/Unit/ExampleTest.php
cp -R "$SRC/overlay/." .

cp .env.example .env   # our .env.example already uses MySQL, R2 and the right session settings
php artisan key:generate --force
echo
echo "Done. Next steps:"
echo "  1. Edit .env: DB_* (create an empty database named 'album' first), R2_* and MAIL_* values (see .env.example)."
echo "  2. php artisan migrate --seed"
echo "  3. npm run dev   (and in another terminal: php artisan serve)"
echo "  4. Sign in with kokonacci@gmail.com (see README for the seeded password)."
