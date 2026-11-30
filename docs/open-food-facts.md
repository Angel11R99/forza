# Open Food Facts product lookup

Packaged-food lookup is optional. It sends only a scanned or manually entered
barcode to the Open Food Facts product endpoint; FORZA does not upload photos,
profile fields, or meal history to that service. Results are cached locally for
30 days and each logged meal stores a snapshot of the product fields, source URL,
and lookup time so the history does not depend on later catalog changes.

Open Food Facts data is community-contributed and may be incomplete or
inaccurate. FORZA presents missing nutrient values as missing, displays the
declared ingredients and allergens when available, and asks people to verify
the package and manufacturer. These products are not added to FORZA's curated
catalog and are not eligible for generated menu recommendations. The integration
does not guarantee allergen safety or prevent cross-contact.

Open Food Facts documents the database under the Open Database License and its
individual contents under the Database Contents License. Product images are
under CC BY-SA; FORZA does not display or cache product images. The lookup
screen attributes Open Food Facts and its database licenses. Requests identify
FORZA with a custom User-Agent and use the product-by-barcode endpoint, not a
search-as-you-type endpoint. Product lookup is subject to Open Food Facts' API
rate limit of 15 product reads per minute per user and service availability.
Before a public release, register the app through the Open Food Facts API usage
form.

The camera scanner uses `mobile_scanner` (BSD-3-Clause), which supports Android
and iOS. iOS permission text explains that the camera is used to read a barcode.
Manual barcode entry and the local food catalog remain available when camera
permission or network access is unavailable.
