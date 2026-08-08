#!/bin/bash

echo "Running Paleoplay for ${INPUT_USER}"
/paleoplay post \
  --user "${INPUT_USER}" \
  --tinify-api-key "${INPUT_TINIFY_API_KEY}" \
  --steam-api-key "${INPUT_STEAM_API_KEY}" \
  --max-images "${INPUT_MAX_IMAGES:-100}"
