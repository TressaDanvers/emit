elf 01 00 00 02 00 3E 00 78 00 40 00 00 00 00 00
    00 00 00 00 01 00 00 00 07 00 00 00
    00 00 40 00 00 00 00 00 00 00 40 00 00 00 00 00
    00 41 00 00 00 00 00 00 00 10 00 00 00 00 00 00

entry:
movi rbp 00 40 40 00 00 00 00 00
pop rcx
store &rbp+48 rcx
store &rbp+40 rsp
movi eax 01 00 00 00
store &rbp+50 rax

arg-loop:
call :next-arg
or rbx rbx
je :args-done
store &rbp+58 rbx
loadb eax &rbx
cmpi eax 2d 00 00 00
jne :arg-file
mov rax rbx
movi edi :flag-version
call :string-equal
je :show-version
mov rax rbx
movi edi :flag-help
call :string-equal
je :show-help
mov rax rbx
movi edi :flag-output
call :string-equal
je :arg-output
jmp :err-unknown-option

arg-file:
load rax &rbp+60
addi rax 01 00 00 00
store &rbp+60 rax
jmp :arg-loop

arg-output:
call :next-arg
or rbx rbx
je :err-no-output-name
store &rbp+38 rbx
jmp :arg-loop

args-done:
load rax &rbp+60
or rax rax
je :err-no-input
load rax &rbp+38
or rax rax
jne :args-named
movi eax :name-bin
store &rbp+38 rax
args-named:
movi eax 01 00 00 00
store &rbp+50 rax

file-loop:
call :next-arg
or rbx rbx
je :all-done
loadb eax &rbx
cmpi eax 2d 00 00 00
jne :open-input
call :next-arg
jmp :file-loop

open-input:
store &rbp+58 rbx
movi eax 02 00 00 00
mov rdi rbx
xor esi esi
xor edx edx
sys
or eax eax
jl :err-open-input
store &rbp+08 rax
xor eax eax
store &rbp+68 rax
store &rbp+78 rax
store &rbp+28 rax
store &rbp+18 rax
movi eax 01 00 00 00
store &rbp+70 rax

read-loop:
xor eax eax
load edi &rbp+08
movi esi 00 20 40 00
movi edx 00 10 00 00
sys
or eax eax
jl :err-read-input
je :file-done
mov ecx eax
movi esi 00 20 40 00

chunk-loop:
loadb eax &rsi
push rsi
push rcx
call :process-byte
pop rcx
pop rsi
load edx &rbp+68
addi edx 01 00 00 00
store &rbp+68 rdx
loadb eax &rsi
cmpi eax 0a 00 00 00
jne :chunk-next
store &rbp+78 rdx
load eax &rbp+70
addi eax 01 00 00 00
store &rbp+70 rax
chunk-next:
addi rsi 01 00 00 00
subi ecx 01 00 00 00
jne :chunk-loop
jmp :read-loop

file-done:
load eax &rbp+18
or eax eax
jne :err-incomplete-hex-byte
movi eax 03 00 00 00
load edi &rbp+08
sys
jmp :file-loop

all-done:
call :flush
movi eax 03 00 00 00
load edi &rbp+10
sys
xor edi edi
jmp :exit

next-arg:
load rcx &rbp+50
load rax &rbp+48
xor ebx ebx
cmp rcx rax
jge :next-arg-done
load rsi &rbp+40
mov rax rcx
shl rax 03
add rsi rax
load rbx &rsi
addi rcx 01 00 00 00
store &rbp+50 rcx
next-arg-done:
ret

process-byte:
load ecx &rbp+28
or ecx ecx
je :not-comment
cmpi eax 0a 00 00 00
jne :byte-done
xor ecx ecx
store &rbp+28 rcx
jmp :byte-done

not-comment:
cmpi eax 20 00 00 00
je :separator
cmpi eax 09 00 00 00
je :separator
cmpi eax 0a 00 00 00
je :separator
cmpi eax 0d 00 00 00
je :separator
cmpi eax 23 00 00 00
je :start-comment
mov ecx eax
subi ecx 30 00 00 00
cmpi ecx 0a 00 00 00
jb :got-nibble
mov ecx eax
ori ecx 20 00 00 00
subi ecx 61 00 00 00
cmpi ecx 06 00 00 00
jae :err-invalid-hex-digit
addi ecx 0a 00 00 00

got-nibble:
load edx &rbp+18
or edx edx
jne :second-nibble
store &rbp+20 rcx
movi edx 01 00 00 00
store &rbp+18 rdx
load rax &rbp+68
store &rbp+80000000 rax
load rax &rbp+70
store &rbp+88000000 rax
load rax &rbp+78
store &rbp+90000000 rax
ret

second-nibble:
load edx &rbp+20
shl edx 04
or edx ecx
xor ecx ecx
store &rbp+18 rcx
jmp :put-byte

separator:
load edx &rbp+18
or edx edx
jne :err-incomplete-hex-byte
ret

start-comment:
load edx &rbp+18
or edx edx
jne :err-incomplete-hex-byte
movi edx 01 00 00 00
store &rbp+28 rdx
byte-done:
ret

put-byte:
load ecx &rbp+30
movi esi 00 30 40 00
add esi ecx
storeb &rsi dl
addi ecx 01 00 00 00
store &rbp+30 rcx
cmpi ecx 00 08 00 00
jne :put-done
call :flush
put-done:
ret

flush:
call :ensure-output
load ecx &rbp+30
or ecx ecx
je :flush-done
movi esi 00 30 40 00
flush-loop:
push rcx
push rsi
movi eax 01 00 00 00
load edi &rbp+10
mov edx ecx
sys
pop rsi
pop rcx
or eax eax
jle :err-write-output
add rsi rax
sub ecx eax
jne :flush-loop
xor eax eax
store &rbp+30 rax
flush-done:
ret

ensure-output:
load rax &rbp+10
or rax rax
jne :ensure-done
movi eax 02 00 00 00
load rdi &rbp+38
movi esi 41 02 00 00
movi edx b6 01 00 00
sys
or eax eax
jl :err-open-output
store &rbp+10 rax
ensure-done:
ret

string-equal:
push rcx
string-equal-loop:
loadb ecx &rax
loadb edx &rdi
cmp ecx edx
jne :string-equal-done
or edx edx
je :string-equal-done
movi edx 01 00 00 00
add rax rdx
add rdi rdx
jmp :string-equal-loop
string-equal-done:
pop rcx
ret

show-version:
movi esi :version-text
movi edx D1 00 00 00
jmp :print-text

show-help:
movi esi :help-text
movi edx 91 00 00 00
print-text:
movi eax 01 00 00 00
movi edi 01 00 00 00
sys
xor edi edi
jmp :exit

fail-exit:
load rax &rbp+10
or rax rax
je :fail-exit-done
movi eax 57 00 00 00
load rdi &rbp+38
sys
fail-exit-done:
movi edi 02 00 00 00
exit:
movi eax 3c 00 00 00
sys

err-unknown-option:
movi eax :msg-unknown-option
jmp :fail-name

err-no-output-name:
movi eax :msg-no-output-name
jmp :fail-plain

err-no-input:
movi eax :msg-no-input
jmp :fail-plain

err-invalid-hex-digit:
movi eax :msg-invalid-hex-digit
load rbx &rbp+68
load rcx &rbp+70
load rdx &rbp+78
jmp :fail-at

err-incomplete-hex-byte:
movi eax :msg-incomplete-hex-byte
load rbx &rbp+80000000
load rcx &rbp+88000000
load rdx &rbp+90000000
jmp :fail-at

fail-at:
store &rbp+B8000000 rax
store &rbp+A0000000 rbx
store &rbp+A8000000 rcx
store &rbp+B0000000 rdx
movi edx 01 00 00 00
movi esi :msg-asm
call :err-puts
movi esi :msg-bold
call :err-puts
load rsi &rbp+58
call :err-puts
movi eax 20 00 00 00
call :err-char
movi eax 28 00 00 00
call :err-char
load eax &rbp+A8000000
call :err-dec
movi eax 2c 00 00 00
call :err-char
load eax &rbp+A0000000
load ebx &rbp+B0000000
sub eax ebx
addi eax 01 00 00 00
call :err-dec
movi eax 29 00 00 00
call :err-char
movi eax 3a 00 00 00
call :err-char
movi esi :msg-reset
call :err-puts
movi eax 20 00 00 00
call :err-char
load rsi &rbp+B8000000
call :err-puts
movi eax 0a 00 00 00
call :err-char
call :show-source
jmp :fail-exit

show-source:
call :source-open
or eax eax
jl :show-source-done
call :source-line
call :source-open
or eax eax
jl :show-source-done
call :source-caret
movi eax 03 00 00 00
load edi &rbp+98000000
sys
show-source-done:
ret

source-open:
movi eax 02 00 00 00
load rdi &rbp+58
xor esi esi
xor edx edx
sys
or eax eax
jl :source-open-done
store &rbp+98000000 rax
mov edi eax
movi eax 08 00 00 00
load esi &rbp+B0000000
xor edx edx
sys
or eax eax
jge :source-open-done
movi eax 03 00 00 00
load edi &rbp+98000000
sys
movi eax ff ff ff ff
source-open-done:
movi edx 01 00 00 00
ret

source-line:
xor eax eax
load edi &rbp+98000000
movi esi 00 20 40 00
movi edx 00 10 00 00
sys
movi edx 01 00 00 00
or eax eax
jle :source-line-end
mov ecx eax
movi esi 00 20 40 00
xor ebx ebx
source-line-scan:
cmp ebx ecx
jge :source-line-put
mov rdi rsi
add rdi rbx
loadb eax &rdi
cmpi eax 0a 00 00 00
je :source-line-found
addi ebx 01 00 00 00
jmp :source-line-scan
source-line-found:
mov ecx ebx
call :err-write
jmp :source-line-end
source-line-put:
call :err-write
jmp :source-line

source-line-end:
movi eax 0a 00 00 00
call :err-char
ret

source-caret:
load eax &rbp+A0000000
load ebx &rbp+B0000000
sub eax ebx
store &rbp+A0000000 rax
source-caret-read:
load eax &rbp+A0000000
or eax eax
je :source-caret-put
xor eax eax
load edi &rbp+98000000
movi esi 00 20 40 00
movi edx 00 10 00 00
sys
movi edx 01 00 00 00
or eax eax
jle :source-caret-pad
mov ecx eax
movi esi 00 20 40 00
source-caret-chunk:
load edi &rbp+A0000000
or edi edi
je :source-caret-put
loadb ebx &rsi
movi eax 20 00 00 00
cmpi ebx 09 00 00 00
jne :source-caret-char
movi eax 09 00 00 00
source-caret-char:
call :err-char
load edi &rbp+A0000000
subi edi 01 00 00 00
store &rbp+A0000000 rdi
addi rsi 01 00 00 00
subi ecx 01 00 00 00
jne :source-caret-chunk
jmp :source-caret-read
source-caret-pad:
load edi &rbp+A0000000
or edi edi
je :source-caret-put
movi eax 20 00 00 00
call :err-char
load edi &rbp+A0000000
subi edi 01 00 00 00
store &rbp+A0000000 rdi
jmp :source-caret-pad
source-caret-put:
movi eax 5e 00 00 00
call :err-char
movi eax 0a 00 00 00
call :err-char
ret

err-open-input:
load rbx &rbp+58
movi edi :msg-cannot-open-input
jmp :fail-sys

err-read-input:
load rbx &rbp+58
movi edi :msg-cannot-read-input
jmp :fail-sys

err-open-output:
load rbx &rbp+38
movi edi :msg-cannot-open-output
jmp :fail-sys

err-write-output:
load rbx &rbp+38
movi edi :msg-cannot-write
jmp :fail-sys

flag-version:
db "--version" 00
flag-help:
db "--help" 00
flag-output:
db "-o" 00

name-bin:
db "out.bin" 00

version-text:
db "emit v1.0.0" 0A
db "Copyright (C) 2026 Tressa Danvers" 0A
db "This is source-available software; see the source for copying conditions.  There is NO" 0A
db "warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE." 0A

help-text:
db "Usage: emit [options] file..." 0A
db "Options:" 0A
db "  -o <file>   Place the output into <file>." 0A
db "  --help      Show this help." 0A
db "  --version   Show the version." 0A


err-write:
push rax
push rdi
push rdx
mov edx ecx
movi eax 01 00 00 00
movi edi 02 00 00 00
sys
pop rdx
pop rdi
pop rax
ret

err-puts:
push rax
push rdi
push rcx
mov rdi rsi
xor ecx ecx
err-puts-scan:
loadb eax &rdi
or eax eax
je :err-puts-write
add rdi rdx
add ecx edx
jmp :err-puts-scan
err-puts-write:
call :err-write
pop rcx
pop rdi
pop rax
ret

err-char:
push rsi
push rcx
movi esi 00 40 40 00
storeb &rsi al
mov ecx edx
call :err-write
pop rcx
pop rsi
ret

err-dec:
push rax
push rbx
push rcx
push rdi
push rsi
mov ebx eax
movi edi :err-powers
xor esi esi
err-dec-next:
load ecx &rdi
or ecx ecx
je :err-dec-done
xor eax eax
err-dec-sub:
cmp ebx ecx
jl :err-dec-digit
sub ebx ecx
add eax edx
jmp :err-dec-sub
err-dec-digit:
or esi eax
cmpi ecx 01 00 00 00
je :err-dec-print
or esi esi
je :err-dec-skip
err-dec-print:
push rcx
movi ecx 30 00 00 00
add eax ecx
call :err-char
pop rcx
err-dec-skip:
movi eax 04 00 00 00
add edi eax
jmp :err-dec-next
err-dec-done:
pop rsi
pop rdi
pop rcx
pop rbx
pop rax
ret

err-errno:
push rbx
push rcx
push rdi
push rsi
mov ecx eax
xor ebx ebx
sub ebx ecx
movi edi :errno-table
err-errno-next:
loadb eax &rdi
or eax eax
je :err-errno-number
cmp eax ebx
je :err-errno-found
err-errno-skip:
loadb eax &rdi
add edi edx
or eax eax
jne :err-errno-skip
jmp :err-errno-next
err-errno-found:
add edi edx
mov esi edi
call :err-puts
jmp :err-errno-done
err-errno-number:
movi esi :msg-error-code
call :err-puts
mov eax ebx
call :err-dec
err-errno-done:
pop rsi
pop rdi
pop rcx
pop rbx
ret

fail-head:
movi edx 01 00 00 00
movi esi :msg-asm
call :err-puts
ret

fail-plain:
push rax
call :fail-head
pop rsi
call :err-puts
movi eax 0a 00 00 00
call :err-char
jmp :fail-exit

fail-name:
push rax
push rbx
call :fail-head
pop rbx
pop rsi
call :err-puts
movi eax 20 00 00 00
call :err-char
movi eax 27 00 00 00
call :err-char
mov rsi rbx
call :err-puts
movi eax 27 00 00 00
call :err-char
movi eax 0a 00 00 00
call :err-char
jmp :fail-exit

fail-sys:
push rax
push rdi
call :fail-head
pop rsi
call :err-puts
movi eax 20 00 00 00
call :err-char
movi eax 27 00 00 00
call :err-char
mov rsi rbx
call :err-puts
movi eax 27 00 00 00
call :err-char
movi eax 3a 00 00 00
call :err-char
movi eax 20 00 00 00
call :err-char
pop rax
call :err-errno
movi eax 0a 00 00 00
call :err-char
jmp :fail-exit

err-powers:
db 00 CA 9A 3B 00 E1 F5 05 80 96 98 00 40 42 0F 00
db A0 86 01 00 10 27 00 00 E8 03 00 00 64 00 00 00
db 0A 00 00 00 01 00 00 00 00 00 00 00

errno-table:
db 01 "Operation not permitted" 00
db 02 "No such file or directory" 00
db 05 "Input/output error" 00
db 09 "Bad file descriptor" 00
db 0C "Cannot allocate memory" 00
db 0D "Permission denied" 00
db 11 "File exists" 00
db 14 "Not a directory" 00
db 15 "Is a directory" 00
db 16 "Invalid argument" 00
db 18 "Too many open files" 00
db 1B "File too large" 00
db 1C "No space left on device" 00
db 1E "Read-only file system" 00
db 24 "File name too long" 00
db 00

msg-asm:
db 1B "[1;31mfatal error:" 1B "[0m " 00
msg-error-code:
db "error " 00
msg-unknown-option:
db "unknown option" 00
msg-cannot-open-output:
db "cannot open output file" 00
msg-cannot-open-input:
db "cannot open input file" 00
msg-cannot-read-input:
db "cannot read input file" 00
msg-cannot-write:
db "cannot write output file" 00
msg-no-output-name:
db "option -o needs a file name" 00
msg-no-input:
db "no input files" 00
msg-invalid-hex-digit:
db "invalid hex digit" 00
msg-incomplete-hex-byte:
db "incomplete hex byte" 00
msg-bold:
db 1B "[1m" 00
msg-reset:
db 1B "[0m" 00
