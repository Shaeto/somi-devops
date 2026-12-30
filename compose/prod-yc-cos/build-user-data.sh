#!/usr/bin/env bash
set -euo pipefail

TEMPLATE_FILE="${1:-user-data.yaml.tmpl}"
INIT_DIR="${2:-./init.d}"
OUTPUT_FILE="${3:-user-data.yaml}"
MAX_BYTES=32768
WARN_BYTES=28672

if [ ! -f "$TEMPLATE_FILE" ]; then
  echo "Error: template file '$TEMPLATE_FILE' not found" >&2
  exit 1
fi

if [ ! -d "$INIT_DIR" ]; then
  echo "Error: directory '$INIT_DIR' not found" >&2
  exit 1
fi

GENERATED_BLOCK="$(mktemp)"
trap 'rm -f "$GENERATED_BLOCK"' EXIT

LC_ALL=C
found=0

for script in "$INIT_DIR"/*.sh; do
  [ -f "$script" ] || continue
  found=1
  filename="$(basename "$script")"

  {
    printf '  - path: /etc/somi-init.d/%s\n' "$filename"
    printf "    permissions: '0755'\n"
    printf '    content: |\n'

    awk '
      NR == 1 && /^#!/ {
        gsub(/\$/, "$$")
        print "      " $0
        next
      }
      /^[[:space:]]*#/ { next }
      {
        gsub(/\$/, "$$")
        if ($0 == "") {
          print ""
        } else {
          print "      " $0
        }
      }
    ' "$script"

    printf '\n'
  } >> "$GENERATED_BLOCK"
done

if [ "$found" -eq 0 ]; then
  echo "Warning: no .sh files found in '$INIT_DIR'" >&2
fi

awk -v block_file="$GENERATED_BLOCK" '
  index($0, "__INIT_D_FILES__") {
    while ((getline line < block_file) > 0) {
      print line
    }
    close(block_file)
    next
  }
  { print }
' "$TEMPLATE_FILE" > "$OUTPUT_FILE"

FILE_SIZE=$(wc -c < "$OUTPUT_FILE" | tr -d '[:space:]')
PERCENT=$(( FILE_SIZE * 100 / MAX_BYTES ))

echo "Generated '$OUTPUT_FILE' (${FILE_SIZE} / ${MAX_BYTES} bytes, ${PERCENT}%)"

if [ "$FILE_SIZE" -gt "$MAX_BYTES" ]; then
  echo "Error: '$OUTPUT_FILE' exceeds Yandex Cloud 32 KB user-data limit (${FILE_SIZE} > ${MAX_BYTES} bytes)" >&2
  exit 1
elif [ "$FILE_SIZE" -ge "$WARN_BYTES" ]; then
  echo "Warning: '$OUTPUT_FILE' is approaching Yandex Cloud 32 KB user-data limit (${PERCENT}%)" >&2
fi
