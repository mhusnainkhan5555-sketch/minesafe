org 100h
jmp boot

attr db 0Fh

banner db 13,10,'========================================',13,10
       db '             MINESAFE',13,10
       db '       underground mine control',13,10
       db '========================================',13,10,'$'

pinPrompt db 13,10,'operator login',13,10,'pin: $'
pinOk db 13,10,'access granted.',13,10,'$'
pinFail db 13,10,'wrong pin.',13,10,'$'

pauseMsg db 13,10,'press any key to continue...$'

menuTxt db 13,10,'--- main menu ---',13,10
        db '1. update sensors',13,10
        db '2. dashboard (with history)',13,10
        db '3. hazard check',13,10
        db '4. evacuation log',13,10
        db '5. exit',13,10
        db 'choice: $'

askGas db 13,10,'methane (0-99): $'
askOxy db 13,10,'oxygen (0-99): $'
askTemp db 13,10,'temp C (0-99): $'
askCrew db 13,10,'workers down (0-99): $'
savedTxt db 13,10,'readings saved to memory.',13,10,'$'

dashHdr db 13,10,'=== mine dashboard ===',13,10,'$'
lblGas db 13,10,'methane : $'
lblOxy db 13,10,'oxygen  : $'
lblTemp db 13,10,'temp    : $'
lblCrew db 13,10,'crew    : $'

lblState db 13,10,'status  : $'
stNorm db 'normal$'
stWarn db 'warning$'
stCrit db 'critical$'

lblVent db 13,10,'vent    : $'
vOn db 'on$'
vOff db 'off$'

opsStop db 13,10,'ops: halted',13,10,'$'
opsGo db 13,10,'ops: active',13,10,'$'

histHdr db 13,10,13,10,'--- recent history (gas,oxy,temp,crew) ---',13,10,'$'
histEmpty db 'none yet.',13,10,'$'
commaTxt db ',$'
crlfTxt db 13,10,'$'

hazHdr db 13,10,'=== hazard check ===',13,10,'$'
hazGas db 13,10,'[!] methane high',13,10,'$'
hazOxy db 13,10,'[!] oxygen low',13,10,'$'
hazTemp db 13,10,'[!] temp high',13,10,'$'
hazNone db 13,10,'no active hazards.',13,10,'$'

evacHdr db 13,10,'=== evacuation ===',13,10,'$'
askRoute db 13,10,'route (1=A, 2=B): $'
lblRoute db 13,10,'route: $'
rtA db 'A$'
rtB db 'B$'
askEvac db 13,10,'evacuated count: $'
badEvac db 13,10,'exceeds crew count.',13,10,'$'
noCrew db 13,10,'set crew count first.',13,10,'$'

repHdr db 13,10,'=== incident summary ===',13,10,'$'
lblTot db 13,10,'total     : $'
lblOut db 13,10,'evacuated : $'
lblLeft db 13,10,'remaining : $'
evacDone db 13,10,'evacuation complete',13,10,'$'
evacPart db 13,10,'evacuation incomplete',13,10,'$'

badChoice db 13,10,'bad input.',13,10,'$'
byeMsg db 13,10,'minesafe stopped.',13,10,'$'

MAX_HIST equ 8
histGas  db MAX_HIST dup(0)
histOxy  db MAX_HIST dup(0)
histTemp db MAX_HIST dup(0)
histCrew db MAX_HIST dup(0)
histCount db 0
histHead  db 0              ; next write slot (ring buffer)

gasVal dw 0
oxyVal dw 21
tempVal dw 25
crewVal dw 0

evacVal dw 0
leftVal dw 0
routeVal dw 1

sevLevel db 0
fanState db 0

boot:
    mov ax, cs
    mov ds, ax
    mov es, ax

    call clear_scr
    mov attr, 0Bh
    lea dx, banner
    call put_str

    mov attr, 0Eh
    call auth_pin
    cmp ax, 1
    jne quit_app

menu_loop:
    call clear_scr
    mov attr, 0Bh
    lea dx, menuTxt
    call put_str

    mov attr, 0Fh
    call get_uint

    cmp ax, 1
    je do_sensors
    cmp ax, 2
    je do_dash
    cmp ax, 3
    je do_hazards
    cmp ax, 4
    je do_evac
    cmp ax, 5
    je quit_app

    mov attr, 0Ch
    lea dx, badChoice
    call put_str
    call wait_key
    jmp menu_loop

do_sensors:
    call clear_scr
    mov attr, 0Bh
    lea dx, dashHdr
    call put_str

    mov attr, 0Eh
    lea dx, askGas
    call put_str
    call get_uint
    cmp ax, 99
    ja do_sensors
    mov gasVal, ax

    lea dx, askOxy
    call put_str
    call get_uint
    cmp ax, 99
    ja do_sensors
    mov oxyVal, ax

    lea dx, askTemp
    call put_str
    call get_uint
    cmp ax, 99
    ja do_sensors
    mov tempVal, ax

    lea dx, askCrew
    call put_str
    call get_uint
    cmp ax, 99
    ja do_sensors
    mov crewVal, ax

    call record_hist

    mov attr, 0Ah
    lea dx, savedTxt
    call put_str
    call wait_key
    jmp menu_loop

do_dash:
    call clear_scr
    mov attr, 0Bh
    lea dx, dashHdr
    call put_str

    mov attr, 0Fh
    lea dx, lblGas
    call put_str
    mov ax, gasVal
    call put_uint

    lea dx, lblOxy
    call put_str
    mov ax, oxyVal
    call put_uint

    lea dx, lblTemp
    call put_str
    mov ax, tempVal
    call put_uint

    lea dx, lblCrew
    call put_str
    mov ax, crewVal
    call put_uint

    call draw_status
    call draw_history
    call wait_key
    jmp menu_loop

record_hist:
    push ax
    push bx

    xor bh, bh
    mov bl, histHead

    mov ax, gasVal
    mov histGas[bx], al

    mov ax, oxyVal
    mov histOxy[bx], al

    mov ax, tempVal
    mov histTemp[bx], al

    mov ax, crewVal
    mov histCrew[bx], al

    inc bl
    cmp bl, MAX_HIST
    jb store_head
    xor bl, bl

store_head:
    mov histHead, bl

    mov al, histCount
    cmp al, MAX_HIST
    jae hist_full
    inc al
    mov histCount, al

hist_full:
    pop bx
    pop ax
    ret

draw_history:
    push ax
    push bx
    push cx
    push dx

    mov attr, 0Bh
    lea dx, histHdr
    call put_str

    cmp histCount, 0
    jne print_entries

    mov attr, 0Eh
    lea dx, histEmpty
    call put_str
    jmp hist_done

print_entries:
    xor ch, ch
    mov cl, histCount

    ; oldest entry index: if full, histHead; else 0
    cmp histCount, MAX_HIST
    jb start_zero
    mov bl, histHead
    jmp entry_loop

start_zero:
    xor bl, bl

entry_loop:
    xor bh, bh
    mov attr, 0Fh

    mov al, histGas[bx]
    xor ah, ah
    call put_uint

    lea dx, commaTxt
    call put_str

    mov al, histOxy[bx]
    xor ah, ah
    call put_uint

    lea dx, commaTxt
    call put_str

    mov al, histTemp[bx]
    xor ah, ah
    call put_uint

    lea dx, commaTxt
    call put_str

    mov al, histCrew[bx]
    xor ah, ah
    call put_uint

    lea dx, crlfTxt
    call put_str

    inc bl
    cmp bl, MAX_HIST
    jb next_entry
    xor bl, bl

next_entry:
    loop entry_loop

hist_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

do_hazards:
    call clear_scr
    mov attr, 0Bh
    lea dx, hazHdr
    call put_str

    mov sevLevel, 0
    mov fanState, 0

    mov ax, gasVal
    cmp ax, 2
    jb chk_o2
    mov sevLevel, 1
    cmp ax, 4
    jae set_crit

chk_o2:
    mov ax, oxyVal
    cmp ax, 19
    ja chk_t
    mov sevLevel, 1
    cmp ax, 17
    jbe set_crit

chk_t:
    mov ax, tempVal
    cmp ax, 40
    jb eval_done
    mov sevLevel, 1
    cmp ax, 50
    jae set_crit
    jmp eval_done

set_crit:
    mov sevLevel, 2

eval_done:
    cmp sevLevel, 0
    je print_flags
    mov fanState, 1

print_flags:
    mov attr, 0Ch
    mov ax, gasVal
    cmp ax, 2
    jb flag_o2
    lea dx, hazGas
    call put_str

flag_o2:
    mov ax, oxyVal
    cmp ax, 19
    ja flag_t
    lea dx, hazOxy
    call put_str

flag_t:
    mov ax, tempVal
    cmp ax, 40
    jb clear_or_not
    lea dx, hazTemp
    call put_str

clear_or_not:
    cmp sevLevel, 0
    jne show_after
    mov attr, 0Ah
    lea dx, hazNone
    call put_str

show_after:
    call draw_status
    call wait_key
    jmp menu_loop

do_evac:
    call clear_scr
    mov attr, 0Ch
    lea dx, evacHdr
    call put_str

    cmp crewVal, 0
    jne pick_route

    mov attr, 0Eh
    lea dx, noCrew
    call put_str
    call wait_key
    jmp menu_loop

pick_route:
    mov attr, 0Eh
    lea dx, askRoute
    call put_str
    call get_uint

    cmp ax, 1
    je set_a
    cmp ax, 2
    je set_b

    mov attr, 0Ch
    lea dx, badChoice
    call put_str
    jmp pick_route

set_a:
    mov routeVal, 1
    jmp show_route

set_b:
    mov routeVal, 2

show_route:
    mov attr, 0Fh
    lea dx, lblRoute
    call put_str
    cmp routeVal, 1
    jne print_b
    lea dx, rtA
    call put_str
    jmp ask_out

print_b:
    lea dx, rtB
    call put_str

ask_out:
    mov attr, 0Eh
    lea dx, askEvac
    call put_str
    call get_uint

    cmp ax, crewVal
    ja bad_out

    mov evacVal, ax
    mov ax, crewVal
    sub ax, evacVal
    mov leftVal, ax

    call clear_scr
    mov attr, 0Bh
    lea dx, repHdr
    call put_str

    mov attr, 0Fh
    lea dx, lblTot
    call put_str
    mov ax, crewVal
    call put_uint

    lea dx, lblOut
    call put_str
    mov ax, evacVal
    call put_uint

    lea dx, lblLeft
    call put_str
    mov ax, leftVal
    call put_uint

    cmp leftVal, 0
    jne partial_evac

    mov attr, 0Ah
    lea dx, evacDone
    call put_str
    call wait_key
    jmp menu_loop

partial_evac:
    mov attr, 0Ch
    lea dx, evacPart
    call put_str
    call wait_key
    jmp menu_loop

bad_out:
    mov attr, 0Ch
    lea dx, badEvac
    call put_str
    jmp ask_out

draw_status:
    mov attr, 0Fh
    lea dx, lblState
    call put_str

    cmp sevLevel, 0
    jne not_norm
    mov attr, 0Ah
    lea dx, stNorm
    call put_str
    jmp vent_line

not_norm:
    cmp sevLevel, 1
    jne is_crit
    mov attr, 0Eh
    lea dx, stWarn
    call put_str
    jmp vent_line

is_crit:
    mov attr, 0Ch
    lea dx, stCrit
    call put_str

vent_line:
    mov attr, 0Fh
    lea dx, lblVent
    call put_str

    cmp fanState, 1
    jne fan_off
    mov attr, 0Ah
    lea dx, vOn
    call put_str
    jmp ops_line

fan_off:
    mov attr, 07h
    lea dx, vOff
    call put_str

ops_line:
    cmp sevLevel, 2
    jne ops_ok
    mov attr, 0Ch
    lea dx, opsStop
    call put_str
    ret

ops_ok:
    mov attr, 0Ah
    lea dx, opsGo
    call put_str
    ret

auth_pin:
    lea dx, pinPrompt
    call put_str
    call get_uint
    cmp ax, 1234
    jne bad_pin

    mov attr, 0Ah
    lea dx, pinOk
    call put_str
    mov ax, 1
    ret

bad_pin:
    mov attr, 0Ch
    lea dx, pinFail
    call put_str
    xor ax, ax
    ret

get_uint:
    push bx
    push cx
    push dx
    xor bx, bx

in_loop:
    mov ah, 01h
    int 21h

    cmp al, 13
    je in_done

    cmp al, 8
    jne chk_digit
    cmp bx, 0
    je in_loop
    push ax
    mov dl, ' '
    mov ah, 02h
    int 21h
    mov dl, 8
    int 21h
    pop ax
    mov ax, bx
    xor dx, dx
    mov cx, 10
    div cx
    mov bx, ax
    jmp in_loop

chk_digit:
    cmp al, '0'
    jb in_loop
    cmp al, '9'
    ja in_loop

    sub al, '0'
    xor ah, ah
    mov cx, ax
    mov ax, bx
    mov dx, 10
    mul dx
    add ax, cx
    mov bx, ax
    jmp in_loop

in_done:
    mov ax, bx
    pop dx
    pop cx
    pop bx
    ret

wait_key:
    push ax
    push dx
    mov attr, 07h
    lea dx, pauseMsg
    call put_str
    mov ah, 07h
    int 21h
    pop dx
    pop ax
    ret

put_str:
    push bx
    mov bl, attr
    call put_color
    pop bx
    ret

put_color:
    push ax
    push bx
    push cx
    push dx
    push si
    mov si, dx

c_loop:
    mov al, [si]
    cmp al, '$'
    je c_done
    call put_char_attr
    inc si
    jmp c_loop

c_done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

put_char_attr:
    push ax
    push bx
    push cx
    push dx

    mov ah, 03h
    mov bh, 0
    int 10h

    cmp al, 13
    je do_cr
    cmp al, 10
    je do_lf

    mov bl, attr
    mov ah, 09h
    mov bh, 0
    mov cx, 1
    int 10h

    inc dl
    cmp dl, 80
    jb set_xy
    inc dh
    mov dl, 0
    jmp set_xy

do_cr:
    mov dl, 0
    jmp set_xy

do_lf:
    inc dh
    cmp dh, 25
    jb set_xy
    push ax
    push bx
    push cx
    push dx
    mov ax, 0601h
    mov bh, 07h
    xor cx, cx
    mov dx, 184Fh
    int 10h
    pop dx
    pop cx
    pop bx
    pop ax
    mov dh, 24

set_xy:
    mov ah, 02h
    mov bh, 0
    int 10h

    pop dx
    pop cx
    pop bx
    pop ax
    ret

put_uint:
    push ax
    push bx
    push cx
    push dx
    mov bx, 10
    xor cx, cx

    cmp ax, 0
    jne div_loop
    mov dl, '0'
    mov ah, 02h
    int 21h
    jmp num_done

div_loop:
    xor dx, dx
    div bx
    push dx
    inc cx
    cmp ax, 0
    jne div_loop

out_digits:
    pop dx
    add dl, '0'
    mov ah, 02h
    int 21h
    loop out_digits

num_done:
    pop dx
    pop cx
    pop bx
    pop ax
    ret

clear_scr:
    mov ax, 0600h
    mov bh, 07h
    mov cx, 0000h
    mov dx, 184Fh
    int 10h

    mov ah, 02h
    mov bh, 0
    mov dx, 0000h
    int 10h
    ret

quit_app:
    call clear_scr
    mov attr, 0Bh
    lea dx, banner
    call put_str
    mov attr, 0Ah
    lea dx, byeMsg
    call put_str
    mov ah, 4Ch
    int 21h
