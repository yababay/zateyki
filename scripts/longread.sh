#!/bin/bash

DIR=$1 || ["$(read -p "Введите имя директории: " dir && echo "$dir")"]
ROUTE="src/routes/${DIR}"

if [ -d "$ROUTE" ]; then
  echo "Директория уже существует: $ROUTE"
  exit 1
else
  mkdir -p "$ROUTE"
  echo "Создана новая директория: $ROUTE"
fi

cat src/routes/_templates/+page.md > "$ROUTE/+page.md"
cat src/routes/_templates/svelte.md >> "$ROUTE/+page.md"
touch "$ROUTE/pinup.webp"
echo "!/$ROUTE/" >> .gitignore
gnome-text-editor "$ROUTE/+page.md" &

