# emit
emit is a hex-binary emitter written in both hex and amd64 machine-assembly.

## build
**requirements:**\
[POSIX](https://pubs.opengroup.org/onlinepubs/9799919799/) Shell\
[sh-utils](https://github.com/TressaDanvers/sh-utils)\
[asm](https://github.com/TressaDanvers/asm)\
[shasum](https://perldoc.perl.org/shasum)

**instructions:**\
The build pipeline is the standard sh-utils pipeline, and it has definitions for `build`, `check`, `deploy`, and `clean`.

## usage
  emit [options] file...

examples:
  emit input.hex -o output.bin
  emit input.hex

options:
  -o <file>   Place the output into <file>.
  --help      Show this help.
  --version   Show the version.
