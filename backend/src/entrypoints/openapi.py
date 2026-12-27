"""Print the web API's OpenAPI document. `npm run api:types` turns it into TypeScript types."""

import json

from entrypoints.web import app

print(json.dumps(app.openapi(), indent=2, sort_keys=True))
