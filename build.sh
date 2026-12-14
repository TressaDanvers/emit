#!/usr/bin/env sh
set -eu

cd "$(dirname "$0")"
build-script-arg "$@" 2>/dev/null || [ "$1" = "hex" ] || err-fatal usage "build.sh [hex|deploy|check|clean]"

PREFIX=${PREFIX:-/usr/local}

command -v shasum >/dev/null || err-fatal tool "shasum not found"

emit_a() {
  hex=$(LC_ALL=C tr -cd '0-9A-Fa-f')
  [ $((${#hex} % 2)) -eq 0 ] || hex="$hex"0
  while [ -n "$hex" ]; do
    printf %b "\\0$(printf %03o "0x${hex%"${hex#??}"}")"
    hex=${hex#??}
  done
}

emit_b() {
  hex=$(LC_ALL=C tr -cd '0-9A-Fa-f')
  [ $((${#hex} % 2)) -eq 0 ] || hex="$hex"0
  printf %s "$hex" | LC_ALL=C awk -v h=0123456789abcdef '{
    $0 = tolower($0)
    for (i = 1; i <= length; i += 2)
      printf "%c", 16 * index(h, substr($0, i, 1)) + index(h, substr($0, i + 1, 1)) - 17
  }'
}

checksum() {
  s=$(shasum -a 256 < "$2")
  [ "${s%% *}" = "$1" ]
}

SRC_SHA=0699fd4752f82c0e5e8d2e75d35124f1921eec5d5726ee2fbbc22e8cc0ee3237
BIN_SHA=de53740bbb79940b4cd67dd7913119b43ece00f79a36da1e39f06d6499fe1319

case "${1:-}" in
  "")
    command -v asm >/dev/null || err-fatal tool "asm not found"
    asm --version 2>/dev/null | grep -q "Tressa Danvers" || err-fatal tool "asm wrong version"
    mkdir -p ./build/stages ./build/symbols || err-fatal build directories
    info build ./build/stages/emit-stage-4
    asm ./src/emit.asm --symbols ./build/symbols/emit.sym -o ./build/stages/emit-stage-4 || err-fatal build stage 4
    pass build emit stage 4
    ;;
  hex)
    mkdir -p ./build/stages || err-fatal build directories
    info build ./build/stages/emit-stage-1-a
    emit_a < ./src/emit.hex > ./build/stages/emit-stage-1-a || err-fatal build stage 1-a
    chmod +x ./build/stages/emit-stage-1-a || err-fatal build stage 1-a
    info build ./build/stages/emit-stage-2-a
    ./build/stages/emit-stage-1-a < ./src/emit-annotated.hex > ./build/stages/emit-stage-2-a || err-fatal build stage 2-a
    chmod +x ./build/stages/emit-stage-2-a || err-fatal build stage 2-a
    info build ./build/stages/emit-stage-1-b
    emit_b < ./src/emit.hex > ./build/stages/emit-stage-1-b || err-fatal build stage 1-b
    chmod +x ./build/stages/emit-stage-1-b || err-fatal build stage 1-b
    info build ./build/stages/emit-stage-2-b
    ./build/stages/emit-stage-1-b < ./src/emit-annotated.hex > ./build/stages/emit-stage-2-b || err-fatal build stage 2-b
    chmod +x ./build/stages/emit-stage-2-b || err-fatal build stage 2-b
    info build ./build/stages/emit-stage-3
    printf "#!/usr/bin/env sh\n%s < \"\$1\" > \"\$3\"\n" "$(pwd)/build/stages/emit-stage-2-b" > ./build/stages/emit-stage-3 || err-fatal build stage 3
    chmod +x ./build/stages/emit-stage-3 || err-fatal build stage 3
    pass build emit stage 1 2 3
    ;;
  deploy)
    umask 022
    if [ -f ./build/stages/emit-stage-4 ]; then
      stage=./build/stages/emit-stage-4
    elif [ -f ./build/stages/emit-stage-3 ]; then
      stage=./build/stages/emit-stage-3
    else
      err-fatal deploy project is not built
    fi
    mkdir -p "$PREFIX/bin" || err-fatal deploy "$PREFIX/bin"
    info deploy emit
    cp "$stage" "$PREFIX/bin/emit" || err-fatal deploy "$PREFIX/bin/emit"
    chmod 755 "$PREFIX/bin/emit" || err-fatal deploy "$PREFIX/bin/emit"
    mkdir -p "$PREFIX/share/man/man1" || err-fatal deploy "$PREFIX/share/man/man1"
    info deploy emit.1
    cp ./doc/emit.1 "$PREFIX/share/man/man1/emit.1" || err-fatal deploy "$PREFIX/share/man/man1/emit.1"
    chmod 644 "$PREFIX/share/man/man1/emit.1" || err-fatal deploy "$PREFIX/share/man/man1/emit.1"
    mkdir -p "$PREFIX/share/doc/emit" || err-fatal deploy "$PREFIX/share/doc/emit"
    info deploy example.hex
    cp ./doc/example.hex "$PREFIX/share/doc/emit/example.hex" || err-fatal deploy "$PREFIX/share/doc/emit/example.hex"
    chmod 644 "$PREFIX/share/doc/emit/example.hex" || err-fatal deploy "$PREFIX/share/doc/emit/example.hex"
    ;;
  check)
    check-sh ./build.sh
    info check sha256 ./src/emit.hex
    checksum $SRC_SHA ./src/emit.hex || err-fatal check checksum
    if [ -f ./build/stages/emit-stage-2-b ]; then
      info check sha256 ./build/stages/emit-stage-2-b
      checksum $BIN_SHA ./build/stages/emit-stage-2-b || err-fatal check checksum
      info check emit-stage-2-a == emit-stage-2-b
      cmp -s ./build/stages/emit-stage-2-a ./build/stages/emit-stage-2-b || err-fatal check emit-stage-2-a != emit-stage-2-b
    else
      warn check hex stages are not built, skipping
    fi
    pass check emit
    ;;
  clean)
    info clean emit
    rm -rf ./build || err-fatal clean ./build
    ;;
esac
