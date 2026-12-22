# App-open counting

1. In your hosting panel, create a MySQL database (or reuse one; the table is
   named `wsearch_devices`).
2. Upload the files in `api/`, including `.htaccess`, to
   `tamilnaduquiz.com/tamilwordsearch/api/`.
3. On the server, copy `config.sample.php` to `config.php` and fill it in.
4. Read the counts at
   `https://tamilnaduquiz.com/tamilwordsearch/api/stats.php?key=YOUR-STATS-KEY`.

The table is created on the first request. `open.php` is public, so treat the
counts as a guide: anyone who studies the app could send made-up opens.

# Download page

Upload `index.html`, `privacy.html` and the `media` folder to
`tamilnaduquiz.com/tamilwordsearch/`. The Google Play button is live; the Apple one reads "Coming soon"
until you add its link in `index.html`.
