# Farm location and satellite imagery

Farm creation and edit now support a one-shot, foreground device location,
pasting a coordinate pair, or entering latitude/longitude manually.
Coordinates remain optional, and both values must be supplied together.
Existing Firestore farm documents already support latitude and longitude;
no database migration is needed. Field coordinates are not sent to Gemini.

## Default: no paid map configuration

- Use **Use current location** while physically at your farm. Android or your
  browser requests permission; inaccurate location is not a surveyed boundary.
- If permission is denied, paste decimal coordinates copied from Google Maps,
  or expand the manual fields. If there is no saved point, **Find farm on map**
  searches the village, district, province and country the user entered.
- Save the farm. On its detail screen, **Open satellite map** opens Google Maps
  centered on the stored point in satellite mode, at zoom 17. Google Maps URLs
  are supported without an API key. The external map requires internet.
- The aerial photo on the interface is generated illustrative photography,
  not imagery of the farm's actual coordinates.

## Optional in-app satellite preview

The app supports an optional MapTiler Cloud static satellite preview.
Create your own restricted public client key in MapTiler Cloud, review its
quota, pricing and attribution terms, and run with the additional flag:

    --dart-define=MAPTILER_API_KEY=YOUR_RESTRICTED_PUBLIC_CLIENT_KEY

The existing Firebase/App Check flags remain unchanged. The **Satellite view**
button is only shown with a key and valid coordinates. It requests a real,
credited satellite image on demand, supports zoom and (on edit) tapping to
recenter/select coordinates. Credits are rendered directly by the provider.
No key is stored in Git or Firestore. A client-side map key is visible to
clients, so restrict it and avoid deploying an unrestricted secret.
Neither Google Maps nor MapTiler imagery is necessarily current. These
features provide visual field inspection, not agronomic remote-sensing
analysis, cadastral boundaries, soil moisture, or vegetation-index estimates.

References:
- https://developers.google.com/maps/documentation/urls/get-started
- https://docs.maptiler.com/cloud/api/static-maps/

## Acceptance checks

On Android and HTTPS/localhost web, choose device location, deny permission,
enter coordinates manually, save/edit, reopen the farm and verify the point.
Use the satellite link and compare the location to the known farm. Test both
English and Urdu, offline manual entry and failed external map opening.
If enabling MapTiler, test map loading, zoom, picking and provider attribution
with your own restricted key. Integration tests use a fake location service.
