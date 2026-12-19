Add or replace these tags in your web/index.html <head>:

    <link rel="icon" href="/favicon.png" type="image/png" sizes="32x32">
    <link rel="icon" href="/favicon.ico" sizes="any">
    <link rel="apple-touch-icon" href="/icons/Icon-192.png">

Add or replace the icons block in your web/manifest.json:

    "icons": [
      { "src": "favicon.png", "type": "image/png", "sizes": "32x32" },
      { "src": "favicon.ico", "type": "image/x-icon", "sizes": "16x16 32x32" },
      { "src": "icons/Icon-192.png", "type": "image/png", "sizes": "192x192" },
      { "src": "icons/Icon-512.png", "type": "image/png", "sizes": "512x512" },
      { "src": "icons/Icon-maskable-192.png", "type": "image/png", "sizes": "192x192", "purpose": "maskable" },
      { "src": "icons/Icon-maskable-512.png", "type": "image/png", "sizes": "512x512", "purpose": "maskable" }
    ]
