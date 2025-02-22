#!/bin/bash
image=$1
shasum=$(cat "$image" | sha1sum | cut -d ' ' -f1)
echo $shasum
fileType=$(cat "$image" | identify - | awk '{print $2}')
base64=$(cat "$image" | base64)
echo $base64
echo "insert into meta.Images(Sha1sum, image, imageformat, VanityUrl) VALUES ('$shasum', '$base64', '$fileType', NULLIF('$2', ''))" \  |
  psql -U new_user -d qbet
