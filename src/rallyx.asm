; ==========================================================================
; Rally-X - ROM de 16 KB
; ==========================================================================
; Generado por tools/mkasm.py a partir del trazado de flujo real.
; Los comentarios provienen de tools/../src/*.notes y estan anclados a
; direccion, de modo que sobreviven a un retrazado.
; ==========================================================================

	org 0x04000


; ----------------------------------------------------------------------
; Direcciones que solo aparecen como VALOR -en un `ld`, no en
; un salto-: son punteros que el codigo se pasa o numeros que
; casualmente coinciden con una direccion. No hay nada que
; trazar en ellas; el equ existe para que el listado ensamble.
; ----------------------------------------------------------------------
l55aah:	equ 0x055aa

; ----------------------------------------------------------------------
; DATOS cabecera: Cabecera del cartucho: AB, INIT 0x4024, y el nombre
;   0x4000..0x4024  (36 bytes)
DATA_cabecera:
	defb 041h,042h,024h,040h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4000  AB$@............
	defb 009h,06eh,065h,077h,052h,041h,04ch,04ch,059h,058h,066h,06fh,072h,020h,04dh,053h	; 4010  .newRALLYXfor MS
	defb 058h,020h,049h,049h	; 4020

; ======================================================================
; CODIGO 0x4024..0x41d3  (431 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== ARRANQUE Y CUADRO =====
; ----------------------------------------------------------------------
arranque:		; INIT: VDP, graficos y RAM (0x4D0E), interrupcion en H.KEYI, la RAM 0xE000-0xE6FF a cero, el guion en 0x4373, la pantalla del titulo; luego el primer cuadro y espera a la interrupcion
	ld sp,0f380h		;4024   ; la pila; la interrupcion la vuelve a poner aqui cada vez
	di			;4027
	call inicia_vdp		;4028   ; registros del VDP, colores, patrones y sprites
	ld hl,interrupcion		;402b   ; H.KEYI = jp 0x405B: la interrupcion no vuelve
	ld a,0c3h		;402e   ; el `jp`...
	ld (0fd9ah),a		;4030   ; ...en H.KEYI...
	ld (0fd9bh),hl		;4033   ; ...y su destino
	ld hl,0e000h		;4036   ; 0xE000-0xE6FF a cero
	ld de,0e001h		;4039   ; copiando cada byte en el siguiente...
	ld bc,006ffh		;403c   ; ...0x700 bytes
	ld (hl),000h		;403f
	ldir		;4041
	ld hl,04373h		;4043   ; el guion empieza en 0x4373
	ld (0e085h),hl		;4046
	call pantalla_titulo		;4049   ; la pantalla del titulo
cuadro_par:		; Los cuadros pares: el azar avanza (0x54EF) y sigue como los impares
	call azar		;404c
cuadro_fin:		; Fin de todo cuadro: el sonido (0x68DC), la interrupcion abierta (R1 = 0xE2) y a esperar la siguiente
	call sonido		;404f   ; los registros del PSG del cuadro
	ei			;4052
	ld bc,0e201h		;4053   ; R1 = 0xE2: pantalla encendida, sprites de 16, interrupcion abierta
	call 00047h		;4056   ; BIOS WRTVDP - Writes data in the VDP-register
L_4059:
	jr L_4059		;4059   ; espera parado; la interrupcion tira la pila y entra por 0x405B
interrupcion:		; H.KEYI: la pila de nuevo en 0xF380, el estado del VDP leido, STOP (0x40E0); en pausa solo calla el PSG. Si no, cuenta 0xE0B6: un cuadro de cada dos va a 0x404C; el otro cambia de pagina, copia los sprites y da un paso al guion
	ld sp,0f380h		;405b
	call 0013eh		;405e   ; BIOS RDVDP - Reads VDP status register | RDVDP: leer el estado baja la interrupcion
	call tecla_stop		;4061
	ld a,(0e0c8h)		;4064   ; 0xE0C8: en pausa
	and a			;4067   ; en pausa no se hace nada mas
	jr z,L_4070		;4068
	call calla		;406a   ; los tres volumenes a 0, y quieto hasta la siguiente
	ei			;406d
L_406E:
	jr L_406E		;406e   ; parado hasta la siguiente
L_4070:
	ld hl,0e0b6h		;4070   ; 0xE0B6 cuenta los cuadros
	inc (hl)			;4073
	ld a,(hl)			;4074
	rra			;4075   ; bit 0 al acarreo: el cuadro par...
	jr nc,cuadro_par		;4076   ; ...va al azar y al sonido, y nada mas
	ld a,(0e0c6h)		;4078   ; 0xE0C6 bit 0: R4 = 3 (patrones en 0x1800) o 1 (0x0800)
	rra			;407b   ; bit 0 de 0xE0C6
	jr c,L_4086		;407c
	ld bc,00304h		;407e   ; R4 = 3
	call 00047h		;4081   ; BIOS WRTVDP - Writes data in the VDP-register
	jr L_408C		;4084
L_4086:
	ld bc,00104h		;4086   ; R4 = 1
	call 00047h		;4089   ; BIOS WRTVDP - Writes data in the VDP-register
L_408C:
	ld bc,0c201h		;408c   ; R1 = 0xC2: pantalla encendida, sprites de 16, sin interrupcion mientras se trabaja
	call 00047h		;408f   ; BIOS WRTVDP - Writes data in the VDP-register
	ld bc,00102h		;4092   ; 0xE08E: R2 = 5 (nombres en 0x1400) o 1 (0x0400): la pagina que se ve
	ld a,(0e08eh)		;4095   ; la pagina que se ve
	and a			;4098
	jr z,L_409E		;4099
	ld bc,00502h		;409b   ; R2 = 5
L_409E:
	call 00047h		;409e   ; BIOS WRTVDP - Writes data in the VDP-register
	ld hl,0e087h		;40a1   ; 0xE087 cuenta los pasos del guion
	inc (hl)			;40a4
	ld hl,0e000h		;40a5   ; la tabla de sprites se escribe en 0xE000 y 0xE094 apunta al primer hueco
	ld (0e094h),hl		;40a8
	ld de,00700h		;40ab   ; los 32 sprites de 0xE000 a la VRAM 0x0700
	ld bc,00080h		;40ae
	call 0005ch		;40b1   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,(0e085h)		;40b4   ; el guion sigue donde cedio
	jp (hl)			;40b7
cede:		; El guion cede el cuadro: guarda su vuelta en 0xE085 y cierra la lista de sprites con 0xD0 en 0xE094
	pop hl			;40b8   ; la vuelta del `call`, que es donde sigue el guion
	ld (0e085h),hl		;40b9
	ld hl,(0e094h)		;40bc   ; la lista de sprites acaba aqui
	ld (hl),0d0h		;40bf
	jp cuadro_fin		;40c1   ; el sonido, y a esperar el cuadro siguiente
cede_sin_sprites:		; Como 0x40B8, pero sin cerrar la lista de sprites (queda la del cuadro anterior)
	pop hl			;40c4
	ld (0e085h),hl		;40c5
	jp cuadro_fin		;40c8
calla:		; Los volumenes de los tres canales del PSG (R8-R10) a 0
	ld a,008h		;40cb
	ld e,000h		;40cd
	call 00093h		;40cf   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG R8
	ld a,009h		;40d2
	ld e,000h		;40d4
	call 00093h		;40d6   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG R9
	ld a,00ah		;40d9
	ld e,000h		;40db
	jp 00093h		;40dd   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG R10, y vuelve
tecla_stop:		; Solo en partida (0xE080): STOP (fila 7, bit 4) entra en 0xE0C7 cada cuadro; cuatro lecturas suelto-suelto-pulsado-pulsado (0x0C) cambian la pausa 0xE0C8
	ld a,(0e080h)		;40e0
	and a			;40e3   ; fuera de partida no hay pausa: 0xE0C8 queda a 0
	jr z,L_40FE		;40e4
	ld a,007h		;40e6
	call 00141h		;40e8   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT fila 7
	ld hl,0e0c7h		;40eb
	rla			;40ee   ; el bit 4 al acarreo...
	rla			;40ef
	rla			;40f0
	rla			;40f1
	rl (hl)		;40f2   ; ...y a la historia: el mas nuevo en el bit 0 (0 = pulsado)
	ld a,(hl)			;40f4   ; las 4 ultimas lecturas
	and 00fh		;40f5
	cp 00ch		;40f7   ; pulsada justo ahora, y sostenida dos lecturas
	ret nz			;40f9
	ld a,(0e0c8h)		;40fa
	cpl			;40fd   ; la pausa cambia
L_40FE:
	ld (0e0c8h),a		;40fe
	ret			;4101
rellena_ventana:		; 24 filas de 23 casillas con el caracter 0x40 desde HL, filas de 32: la ventana del mapa en blanco
	ld b,018h		;4102   ; 24 filas
L_4104:
	push bc			;4104
	push hl			;4105
	ld bc,00017h		;4106   ; 23 caracteres...
	ld a,040h		;4109   ; ...en blanco
	call 00056h		;410b   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	pop hl			;410e
	ld bc,00020h		;410f   ; la fila siguiente
	add hl,bc			;4112
	pop bc			;4113
	djnz L_4104		;4114
	ret			;4116
prepara_ronda_vram:		; Las dos paginas: ventana del mapa en blanco; patrones 0x80-0x9F a cero; 0xA0-0xDF, cuatro veces los 16 de 0x42B3; 0xE0-0xFF de 0x41D3; los colores de 0x80-0xFF de uno de los 4 juegos de 0x4333 segun la ronda (bits 2-3 de 0xE0B0)
	ld hl,00400h		;4117   ; la ventana de la pagina 0x0400...
	call rellena_ventana		;411a   ; ...de la pagina 0x0400...
	ld hl,01400h		;411d   ; ...y la de 0x1400
	call rellena_ventana		;4120   ; ...y de la 0x1400
	ld hl,00c00h		;4123   ; los patrones 0x80-0x9F de las dos paginas a cero
	ld bc,00100h		;4126   ; 256 bytes: 32 caracteres
	xor a			;4129   ; a 0
	call 00056h		;412a   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	ld hl,01c00h		;412d
	ld bc,00100h		;4130   ; 256 bytes
	xor a			;4133
	call 00056h		;4134   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	ld hl,042b3h		;4137   ; los 16 patrones de 0x42B3 en 0xA0-0xAF...
	ld de,00d00h		;413a
	ld bc,00080h		;413d   ; 0x80 bytes: 16 patrones
	call 0005ch		;4140   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,042b3h		;4143   ; ...0xB0-0xBF...
	ld de,01d00h		;4146
	ld bc,00080h		;4149   ; 0x80
	call 0005ch		;414c   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,042b3h		;414f   ; ...0xC0-0xCF...
	ld de,00d80h		;4152
	ld bc,00080h		;4155
	call 0005ch		;4158   ; BIOS LDIRVM - Block transfers to VRAM from memory | 0x80
	ld hl,042b3h		;415b   ; ...y 0xD0-0xDF, en las dos paginas
	ld de,01d80h		;415e   ; pagina 0x1400
	ld bc,00080h		;4161
	call 0005ch		;4164   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,042b3h		;4167
	ld de,00e00h		;416a   ; 0xC0
	ld bc,00080h		;416d
	call 0005ch		;4170   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,042b3h		;4173
	ld de,01e00h		;4176   ; 0xD0 de la 0x1400...
	ld bc,00080h		;4179
	call 0005ch		;417c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,042b3h		;417f
	ld de,00e80h		;4182   ; 0xD0
	ld bc,00080h		;4185
	call 0005ch		;4188   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,042b3h		;418b
	ld de,01e80h		;418e   ; en la 0x1400
	ld bc,00080h		;4191
	call 0005ch		;4194   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,041d3h		;4197   ; 0xE0-0xFF, en las dos paginas
	ld de,00f00h		;419a   ; 0xE0
	ld bc,00100h		;419d
	call 0005ch		;41a0   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,041d3h		;41a3
	ld de,01f00h		;41a6   ; 0xE0 de la 0x1400
	ld bc,00100h		;41a9
	call 0005ch		;41ac   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,04333h		;41af   ; juego de color: (ronda >> 2) & 3
	ld a,(0e0b0h)		;41b2   ; la ronda
	rra			;41b5   ; bits 2-3...
	rra			;41b6
	and 003h		;41b7   ; ...a 0-3
	jr z,L_41CA		;41b9   ; juego 0
	ld hl,04343h		;41bb   ; juego 1
	dec a			;41be   ; juego 1
	jr z,L_41CA		;41bf
	ld hl,04353h		;41c1   ; juego 2
	dec a			;41c4   ; juego 2
	jr z,L_41CA		;41c5
	ld hl,04363h		;41c7   ; juego 3
L_41CA:
	ld de,00790h		;41ca   ; los colores de los caracteres 0x80-0xFF
	ld bc,00010h		;41cd   ; 16 grupos de 8 caracteres
	jp 0005ch		;41d0   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM, y vuelve

; ----------------------------------------------------------------------
; DATOS patrones_e0: Los patrones de los caracteres 0xE0-0xFB (0x100 bytes
;   desde aqui: los ultimos 0x20 son los primeros de 0x42B3)
;   0x41d3..0x42b3  (224 bytes)
DATA_patrones_e0:
	defb 000h,001h,001h,001h,001h,001h,001h,000h,000h,003h,003h,003h,003h,003h,003h,000h	; 41d3  ................
	defb 000h,007h,007h,007h,007h,007h,007h,000h,000h,00fh,00fh,00fh,00fh,00fh,00fh,000h	; 41e3  ................
	defb 000h,01fh,01fh,01fh,01fh,01fh,01fh,000h,000h,03fh,03fh,03fh,03fh,03fh,03fh,000h	; 41f3  .........??????.
	defb 000h,07fh,07fh,07fh,07fh,07fh,07fh,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,000h	; 4203  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,004h,004h,004h,004h,004h,004h,000h	; 4213  ................
	defb 000h,00ch,00ch,00ch,00ch,00ch,00ch,000h,000h,01ch,01ch,01ch,01ch,01ch,01ch,000h	; 4223  ................
	defb 000h,03ch,03ch,03ch,03ch,03ch,03ch,000h,000h,07ch,07ch,07ch,07ch,07ch,07ch,000h	; 4233  .<<<<<<..||||||.
	defb 000h,0fch,0fch,0fch,0fch,0fch,0fch,000h,000h,0fch,0fch,0fch,0fch,0fch,0fch,000h	; 4243  ................
	defb 000h,000h,000h,000h,000h,000h,030h,030h,000h,000h,000h,000h,000h,000h,000h,082h	; 4253  ......00........
	defb 000h,07eh,060h,07ch,060h,060h,000h,008h,000h,066h,066h,066h,066h,03ch,000h,020h	; 4263  .~`|``...ffff<. 
	defb 000h,07eh,060h,07ch,060h,07eh,080h,082h,000h,060h,060h,060h,060h,07eh,000h,008h	; 4273  .~`|`~...````~..
	defb 000h,000h,000h,000h,000h,000h,000h,020h,000h,000h,000h,000h,000h,000h,006h,086h	; 4283  ....... ........
	defb 000h,001h,00bh,00fh,00bh,001h,001h,003h,01bh,01fh,019h,000h,000h,000h,000h,000h	; 4293  ................
	defb 000h,080h,0d0h,0f0h,0d0h,080h,080h,0c0h,0d8h,0f8h,098h,000h,000h,000h,000h,000h	; 42a3  ................

; ----------------------------------------------------------------------
; DATOS patrones_a0: 16 patrones (0x80 bytes) que van cuatro veces a 0xA0-0xDF
;   0x42b3..0x4333  (128 bytes)
DATA_patrones_a0:
	defb 0c0h,0c0h,000h,000h,000h,000h,000h,000h,030h,030h,000h,000h,000h,000h,000h,000h	; 42b3  ........00......
	defb 00ch,00ch,000h,000h,000h,000h,000h,000h,003h,003h,000h,000h,000h,000h,000h,000h	; 42c3  ................
	defb 000h,000h,0c0h,0c0h,000h,000h,000h,000h,000h,000h,030h,030h,000h,000h,000h,000h	; 42d3  ..........00....
	defb 000h,000h,00ch,00ch,000h,000h,000h,000h,000h,000h,003h,003h,000h,000h,000h,000h	; 42e3  ................
	defb 000h,000h,000h,000h,0c0h,0c0h,000h,000h,000h,000h,000h,000h,030h,030h,000h,000h	; 42f3  ............00..
	defb 000h,000h,000h,000h,00ch,00ch,000h,000h,000h,000h,000h,000h,003h,003h,000h,000h	; 4303  ................
	defb 000h,000h,000h,000h,000h,000h,0c0h,0c0h,000h,000h,000h,000h,000h,000h,030h,030h	; 4313  ..............00
	defb 000h,000h,000h,000h,000h,000h,00ch,00ch,000h,000h,000h,000h,000h,000h,003h,003h	; 4323  ................

; ----------------------------------------------------------------------
; DATOS colores_ronda: Cuatro juegos de 16 colores para los caracteres
;   0x80-0xFF (tabla 0x0790); el de la ronda sale de sus bits 2-3
;   0x4333..0x4373  (64 bytes)
DATA_colores_ronda:
	defb 0deh,0edh,0f5h,0f5h,0a5h,0a5h,0f5h,0f5h,015h,015h,065h,065h,0a1h,0a1h,0f1h,0a1h	; 4333  ..........ee....
	defb 04eh,0e4h,0f5h,0f5h,0a5h,0a5h,0f5h,0f5h,015h,015h,065h,065h,0a1h,0a1h,0f1h,0a1h	; 4343  N.........ee....
	defb 06eh,0e6h,0f5h,0f5h,0a5h,0a5h,0f5h,0f5h,015h,015h,065h,065h,0a1h,0a1h,0f1h,0a1h	; 4353  n.........ee....
	defb 02eh,0e2h,0f5h,0f5h,0a5h,0a5h,0f5h,0f5h,015h,015h,065h,065h,0a1h,0a1h,0f1h,0a1h	; 4363  ..........ee....

; ======================================================================
; CODIGO 0x4373..0x455d  (490 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL GUION: TITULO, RONDAS, CHOQUE Y GAME OVER =====
; ----------------------------------------------------------------------
guion:		; El guion empieza: record 20.000 (0xE081, BCD), puntos a 0
	ld hl,00200h		;4373   ; record: 0xE081 = 0x00, 0xE082 = 0x02 (00 02 00 00 = 20.000)
	ld (0e081h),hl		;4376
	ld h,000h		;4379
	ld (0e083h),hl		;437b   ; los puntos y lo que les sigue a cero
	ld (0e0b1h),hl		;437e
	ld (0e0b3h),hl		;4381
titulo:		; El titulo: fuera de partida (0xE080 = 0), pantalla apagada, la pantalla del titulo; espera un boton (A, B o espacio) y empieza la partida
	xor a			;4384
	ld (0e080h),a		;4385
	ld bc,08201h		;4388   ; R1 = 0x82: pantalla apagada y sin interrupcion mientras se pinta
	call 00047h		;438b   ; BIOS WRTVDP - Writes data in the VDP-register
	call pantalla_titulo		;438e
L_4391:
	call cede		;4391   ; un cuadro
	call lee_mando		;4394   ; 0 = pulsado: los bits 4, 5 y 7
	ld a,c			;4397   ; los pulsados a 1
	cpl			;4398
	and 0f0h		;4399   ; los botones (A, B, espacio)
	jr z,L_4391		;439b   ; ninguno: otro cuadro
partida:		; Partida nueva: ronda 0, vidas extra dadas 0, puntos 0, en partida, 2 vidas de reserva (0xE0B5); suena la musica de la salida (0xE520) y espera a que acabe; las dos paginas en blanco
	xor a			;439d
	ld (0e0b0h),a		;439e   ; las vidas extra dadas
	ld (0e0beh),a		;43a1
	ld hl,00000h		;43a4   ; los puntos
	ld (0e0b1h),hl		;43a7
	ld (0e0b3h),hl		;43aa
	inc a			;43ad   ; en partida
	ld (0e080h),a		;43ae
	ld a,002h		;43b1   ; 2 vidas de reserva
	ld (0e0b5h),a		;43b3
	call cede		;43b6
	ld a,001h		;43b9   ; la musica de la salida...
	ld (0e520h),a		;43bb
L_43BE:
	call cede		;43be
	ld a,(0e520h)		;43c1   ; ...y se espera a que acabe
	and a			;43c4
	jr nz,L_43BE		;43c5
	ld hl,00400h		;43c7   ; la pagina 0x0400 entera en blanco...
	ld bc,00300h		;43ca
	ld a,040h		;43cd
	call 00056h		;43cf   ; BIOS FILVRM - Fills VRAM with value
	ld hl,01400h		;43d2   ; ...y la 0x1400
	ld bc,00300h		;43d5
	ld a,040h		;43d8
	call 00056h		;43da   ; BIOS FILVRM - Fills VRAM with value
ronda:		; Ronda nueva: 0xE0B0 + 1 (tras la 255, la 240); la VRAM de la ronda, sus datos (0x71AF), las rocas y las banderas en sitios al azar; 0xE0B7 = 1 para que la gasolina gaste al primer paso
	call cede		;43dd
	ld hl,0e0b0h		;43e0   ; la ronda
	inc (hl)			;43e3
	jr nz,L_43E8		;43e4
	ld (hl),0f0h		;43e6   ; tras la 255, la 240
L_43E8:
	call prepara_ronda_vram		;43e8   ; la VRAM de la ronda
	call cede		;43eb
	ld a,008h		;43ee   ; las nubes: la siguiente sera la de 0xE400
	ld (0e0aah),a		;43f0
	call ronda_datos		;43f3   ; rocas, coches, gasolina y velocidades
	call pon_rocas		;43f6   ; las rocas
	call pon_banderas		;43f9   ; las banderas
	ld a,001h		;43fc
	ld (0e0b7h),a		;43fe
	xor a			;4401
	ld (0e0afh),a		;4402   ; la ronda no esta acabada
vuelta:		; Empieza (o vuelve a empezar tras un choque) la ronda: los coches rojos en su sitio, banderas y rocas a pantalla, el coche abajo mirando arriba; sin bandera doble, la cuenta de banderas cogidas 0xE0AC a 0 (las cogidas siguen cogidas), gasolina llena (60), sin humo
	call coches_empiezan		;4405   ; los coches rojos
	call banderas_a_pantalla		;4408   ; las banderas a pantalla
	call rocas_a_pantalla		;440b   ; las rocas a pantalla
	call empieza_mapa		;440e   ; el coche y el mapa
	xor a			;4411
	ld (0e08eh),a		;4412   ; la pagina que se ve, la 0x0400
	ld (0e0adh),a		;4415   ; sin bandera doble
	ld (0e0c9h),a		;4418   ; sin choque
	ld (0e561h),a		;441b   ; sin alarma
	ld (0e0ach),a		;441e   ; tras un choque, la siguiente bandera vuelve a valer 100
	ld (0e0c5h),a		;4421   ; con gasolina
	ld hl,03c01h		;4424   ; 0xE0B8 = 1 (decimas), 0xE0B9 = 60: el deposito lleno
	ld (0e0b8h),hl		;4427
	ld hl,0079ch		;442a   ; los colores de 0x079C/0x079D a 0xA1: la gasolina sin alarma
	ld a,0a1h		;442d   ; VRAM: el color de 0xE0-0xE7...
	call 0004dh		;442f   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,0079dh		;4432
	ld a,0a1h		;4435   ; ...y de 0xE8-0xEF
	call 0004dh		;4437   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,04633h		;443a   ; "ROUND" y la ronda (99 como mucho) en dos cifras, a la fila 23 de la derecha
	ld de,0e1e0h		;443d
	ld bc,00006h		;4440
	ldir		;4443
	ld a,(0e0b0h)		;4445
	cp 063h		;4448   ; 99 como mucho
	jr c,L_444E		;444a
	ld a,063h		;444c
L_444E:
	ld c,040h		;444e   ; C: decenas, empezando en el blanco 0x40
L_4450:
	cp 00ah		;4450   ; restando decenas
	jr c,L_445B		;4452
	sub 00ah		;4454
	res 6,c		;4456   ; la primera decena: del blanco a la cifra 1
	inc c			;4458
	jr L_4450		;4459
L_445B:
	ex de,hl			;445b
	ld (hl),c			;445c   ; la decena...
	inc hl			;445d
	ld (hl),a			;445e   ; ...y las unidades detras de "ROUND "
	ld hl,04639h		;445f   ; el rotulo de la gasolina, fila 5
	ld de,004b7h		;4462
	ld bc,00008h		;4465
	call 0005ch		;4468   ; BIOS LDIRVM - Block transfers to VRAM from memory | en la pagina 0x0400...
	ld hl,04639h		;446b
	ld de,014b7h		;446e
	ld bc,00008h		;4471
	call 0005ch		;4474   ; BIOS LDIRVM - Block transfers to VRAM from memory | ...y en la 0x1400
	ld hl,0e1e0h		;4477   ; "ROUND nn" en la fila 23...
	ld de,006f7h		;447a
	ld bc,00008h		;447d
	call 0005ch		;4480   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e1e0h		;4483   ; ...de las dos paginas
	ld de,016f7h		;4486
	ld bc,00008h		;4489
	call 0005ch		;448c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e400h		;448f   ; las nubes, el rumbo, el dibujo del coche y el humo a cero
	ld de,0e401h		;4492
	ld bc,0008fh		;4495
	xor a			;4498
	ld (0e091h),a		;4499   ; el rumbo: arriba
	ld (0e0abh),a		;449c   ; el dibujo del coche: arriba
	ld (0e0a7h),a		;449f   ; sin humo
	ld (hl),a			;44a2
	ldir		;44a3   ; las 9 nubes de 0xE400 a cero
	call vidas		;44a5   ; las vidas
	call radar		;44a8   ; el radar
	ld a,(0e0b0h)		;44ab   ; ronda de desafio (bits 0 y 1 de la ronda a 1: la 3, la 7...): su explicacion y su melodia
	rra			;44ae   ; bit 0...
	jr nc,paso		;44af
	rra			;44b1
	jr nc,paso		;44b2   ; ...y bit 1: desafio
	call desafio_texto		;44b4
	ld a,001h		;44b7   ; la melodia de antes del desafio...
	ld (0e565h),a		;44b9
L_44BC:
	call cede_sin_sprites		;44bc   ; ...un cuadro sin tocar los sprites...
	ld a,(0e565h)		;44bf
	and a			;44c2
	jr nz,L_44BC		;44c3   ; ...hasta que acaba
paso:		; Un paso de la partida (cada dos cuadros): marcador, coche, mapa, coches rojos, rocas, banderas, nubes, humo y gasolina; luego mira si la ronda se acabo, si se cogio la L o si hubo choque
	call cede		;44c5
	ld a,(0e087h)		;44c8   ; los patrones que se ven son los que se escribieron en el paso anterior (0x4E0C escribe en la otra mitad)
	ld (0e0c6h),a		;44cb
	ld a,001h		;44ce   ; la musica de la ronda suena
	ld (0e510h),a		;44d0
	call marcador_parpadea		;44d3   ; SCORE parpadeando
	call coche		;44d6   ; el coche del jugador
	call desliza		;44d9   ; el mapa y el radar
	call coches_rojos		;44dc   ; los coches rojos
	call rocas		;44df   ; las rocas
	call banderas		;44e2   ; las banderas
	call nubes		;44e5   ; las nubes
	call humo		;44e8   ; el humo
	call gasolina		;44eb   ; la gasolina
	ld a,(0e0afh)		;44ee   ; las 10 banderas cogidas
	and a			;44f1
	jp nz,ronda_acabada		;44f2
	ld a,(0e0bbh)		;44f5   ; la L cogida
	and a			;44f8
	jp nz,bandera_l		;44f9
	ld a,(0e0c9h)		;44fc   ; sin choque: otro paso
	and a			;44ff
	jr z,paso		;4500
choque:		; Un choque: la musica para, suena el choque (0xE562); el coche del jugador (el primer sprite) pasa al cartel BANG (dibujo 0x44) en rojo; a los 20 pasos se quitan los demas sprites; a los 40, una vida menos y otra vez la ronda (o la siguiente si era de desafio); sin vidas, GAME OVER
	xor a			;4502
	ld (0e510h),a		;4503   ; la musica para
	ld (0e087h),a		;4506   ; los pasos, desde 0
	inc a			;4509
	ld (0e562h),a		;450a   ; el ruido del choque
	ld hl,00844h		;450d   ; el sprite 0 es el coche: el cartel BANG (dibujo 0x44), color 8
	ld (0e002h),hl		;4510
L_4513:
	call cede_sin_sprites		;4513   ; 20 pasos...
	ld a,(0e087h)		;4516
	cp 014h		;4519
	jr c,L_4513		;451b
	ld a,0d0h		;451d   ; la lista de sprites acaba tras el coche
	ld (0e004h),a		;451f
L_4522:
	call cede_sin_sprites		;4522   ; ...y hasta los 40
	ld a,(0e087h)		;4525
	cp 028h		;4528
	jr c,L_4522		;452a
	ld a,(0e0b5h)		;452c   ; las vidas de reserva
	and a			;452f
	jr z,game_over		;4530
	dec a			;4532
	ld (0e0b5h),a		;4533   ; una menos
	ld a,(0e0b0h)		;4536   ; en una ronda de desafio, un choque la acaba: a la siguiente
	cpl			;4539
	and 003h		;453a
	jp z,ronda		;453c   ; desafio: la ronda siguiente
	jp vuelta		;453f   ; la misma ronda, otra vez
game_over:		; GAME OVER: dos sprites (0x455D) durante 80 pasos, y al titulo (el record se queda)
	ld hl,0455dh		;4542   ; los dos sprites del GAME OVER
	ld de,0e000h		;4545
	ld bc,00009h		;4548
	ldir		;454b
L_454D:
	call cede_sin_sprites		;454d   ; 80 pasos
	ld a,(0e087h)		;4550
	cp 050h		;4553
	jr c,L_454D		;4555
	call cede		;4557
	jp titulo		;455a   ; al titulo

; ----------------------------------------------------------------------
; DATOS sprites_game_over: Los sprites del GAME OVER: dibujos 0xD0 y 0xD4 (X
;   0x50 y 0x60, Y 0x57, color 15) y el fin 0xD0
;   0x455d..0x4566  (9 bytes)
DATA_sprites_game_over:
	defb 057h,050h,0d0h,00fh,057h,060h,0d4h,00fh,0d0h	; 455d  WP..W`...

; ======================================================================
; CODIGO 0x4566..0x4633  (205 bytes)
; ======================================================================


ronda_acabada:		; Las 10 banderas cogidas: la musica de la ronda para, suena la del fin (0xE530) y, al acabar, la gasolina que queda se cuenta: 10 puntos cada 4, 3, 2 o 1 decimas (rondas 1-3, 4-7, 8-11, 12 en adelante), con la escala sonando a ratos (0xE551); con el deposito vacio, ronda nueva
	xor a			;4566
	ld (0e510h),a		;4567   ; la musica de la ronda para
	ld (0e0bbh),a		;456a   ; sin L
	inc a			;456d
	ld (0e530h),a		;456e   ; la musica del fin de ronda...
	call marcador		;4571   ; ...con el marcador...
L_4574:
	call cede_sin_sprites		;4574
	ld a,(0e530h)		;4577   ; ...hasta que acaba
	and a			;457a
	jr nz,L_4574		;457b
	ld a,(0e0b0h)		;457d   ; cuantas decimas por cada 10 puntos, segun la ronda
	cp 00ch		;4580   ; ronda 12 o mas: 1 decima
	jp nc,cuenta_ronda_1		;4582
	cp 008h		;4585   ; 8-11: 2 decimas
	jr nc,cuenta_ronda_2		;4587
	cp 004h		;4589   ; 4-7: 3 decimas
	jr nc,cuenta_ronda_3		;458b
L_458D:
	call cede_sin_sprites		;458d
	xor a			;4590
	ld (0e551h),a		;4591   ; la escala, callada en este paso
	ld b,002h		;4594   ; 2 veces por paso
L_4596:
	ld a,(0e0b9h)		;4596   ; la gasolina
	and a			;4599
	jp z,ronda		;459a   ; acabada: ronda nueva
	call cuenta_4		;459d
	djnz L_4596		;45a0
	ld a,001h		;45a2   ; la escala suena en el paso siguiente
	ld (0e551h),a		;45a4
	jr L_458D		;45a7
cuenta_4:		; 4 decimas de gasolina por 10 puntos
	push bc			;45a9
	call gasta_decima		;45aa   ; 4 decimas
	call gasta_decima		;45ad
	call gasta_decima		;45b0
	call gasta_decima		;45b3
	call suma_10		;45b6   ; +10 puntos
	pop bc			;45b9
	ret			;45ba
cuenta_ronda_3:		; La cuenta de 3 decimas (rondas 4-7), de 3 en 3 por paso
	call cede_sin_sprites		;45bb
	xor a			;45be
	ld (0e551h),a		;45bf
	ld b,003h		;45c2   ; 3 veces por paso
L_45C4:
	ld a,(0e0b9h)		;45c4   ; la gasolina
	and a			;45c7
	jp z,ronda		;45c8   ; acabada: ronda nueva
	call cuenta_3		;45cb   ; 3 decimas, 10 puntos
	djnz L_45C4		;45ce   ; 3 veces
	ld a,001h		;45d0
	ld (0e551h),a		;45d2   ; la escala suena en el siguiente
	jr cuenta_ronda_3		;45d5
cuenta_3:		; 3 decimas de gasolina por 10 puntos
	push bc			;45d7
	call gasta_decima		;45d8   ; 3 decimas
	call gasta_decima		;45db
	call gasta_decima		;45de
	call suma_10		;45e1   ; +10 puntos
	pop bc			;45e4
	ret			;45e5
cuenta_ronda_2:		; La cuenta de 2 decimas (rondas 8-11), de 4 en 4 por paso
	call cede_sin_sprites		;45e6
	xor a			;45e9
	ld (0e551h),a		;45ea
	ld b,004h		;45ed   ; 4 veces por paso
L_45EF:
	ld a,(0e0b9h)		;45ef   ; la gasolina
	and a			;45f2
	jp z,ronda		;45f3   ; acabada: ronda nueva
	call cuenta_2		;45f6   ; 2 decimas, 10 puntos
	djnz L_45EF		;45f9   ; 4 veces
	ld a,001h		;45fb
	ld (0e551h),a		;45fd   ; la escala suena en el siguiente
	jr cuenta_ronda_2		;4600
cuenta_2:		; 2 decimas de gasolina por 10 puntos
	push bc			;4602
	call gasta_decima		;4603   ; 2 decimas
	call gasta_decima		;4606
	call suma_10		;4609   ; +10 puntos
	pop bc			;460c
	ret			;460d
cuenta_ronda_1:		; La cuenta de 1 decima (ronda 12 en adelante), de 8 en 8 por paso
	call cede_sin_sprites		;460e
	xor a			;4611
	ld (0e551h),a		;4612
	ld b,008h		;4615   ; 8 veces por paso
L_4617:
	ld a,(0e0b9h)		;4617   ; la gasolina
	and a			;461a
	jp z,ronda		;461b   ; acabada: ronda nueva
	call cuenta_1		;461e   ; 1 decima, 10 puntos
	djnz L_4617		;4621   ; 8 veces
	ld a,001h		;4623
	ld (0e551h),a		;4625   ; la escala suena en el siguiente
	jr cuenta_ronda_1		;4628
cuenta_1:		; 1 decima de gasolina por 10 puntos
	push bc			;462a
	call gasta_decima		;462b   ; 1 decima
	call suma_10		;462e   ; +10 puntos
	pop bc			;4631
	ret			;4632

; ----------------------------------------------------------------------
; DATOS txt_round: "ROUND" y un blanco (0x40), copiado a 0xE1E0 para ponerle
;   las cifras detras
;   0x4633..0x4639  (6 bytes)
DATA_txt_round:
	defb 052h,04fh,055h,04eh,044h,040h	; 4633

; ----------------------------------------------------------------------
; DATOS txt_fuel: Los caracteres 0xF0-0xF7: el rotulo de la gasolina, en la
;   fila 5 de la derecha
;   0x4639..0x4641  (8 bytes)
DATA_txt_fuel:
	defb 0f0h,0f1h,0f2h,0f3h,0f4h,0f5h,0f6h,0f7h	; 4639  ........

; ======================================================================
; CODIGO 0x4641..0x477c  (315 bytes)
; ======================================================================


bandera_l:		; La L: la gasolina se guarda (0xE0BC) y se cuenta en puntos como al final de la ronda, pero sin parar la musica; al acabar, la gasolina vuelve (0x46C2) y sigue el paso
	ld hl,(0e0b8h)		;4641   ; la gasolina de ahora, guardada
	ld (0e0bch),hl		;4644
	ld a,(0e0b0h)		;4647
	cp 00ch		;464a
	jr nc,L_46A7		;464c
	cp 008h		;464e
	jr nc,L_468C		;4650
	cp 004h		;4652
	jr nc,L_4671		;4654
L_4656:
	call cede_sin_sprites		;4656
	xor a			;4659
	ld (0e551h),a		;465a
	ld b,002h		;465d
L_465F:
	ld a,(0e0b9h)		;465f   ; la gasolina
	and a			;4662
	jr z,bandera_l_fin		;4663   ; acabada: la gasolina vuelve
	call cuenta_4		;4665   ; 4 decimas, 10 puntos
	djnz L_465F		;4668
	ld a,001h		;466a
	ld (0e551h),a		;466c
	jr L_4656		;466f
L_4671:
	call cede_sin_sprites		;4671
	xor a			;4674
	ld (0e551h),a		;4675
	ld b,003h		;4678
L_467A:
	ld a,(0e0b9h)		;467a   ; la gasolina
	and a			;467d
	jr z,bandera_l_fin		;467e   ; acabada
	call cuenta_3		;4680   ; 3 decimas, 10 puntos
	djnz L_467A		;4683   ; 3 veces
	ld a,001h		;4685
	ld (0e551h),a		;4687   ; la escala en el siguiente
	jr L_4671		;468a
L_468C:
	call cede_sin_sprites		;468c
	xor a			;468f
	ld (0e551h),a		;4690
	ld b,004h		;4693
L_4695:
	ld a,(0e0b9h)		;4695   ; la gasolina
	and a			;4698
	jr z,bandera_l_fin		;4699   ; acabada
	call cuenta_2		;469b   ; 2 decimas, 10 puntos
	djnz L_4695		;469e   ; 4 veces
	ld a,001h		;46a0
	ld (0e551h),a		;46a2   ; la escala en el siguiente
	jr L_468C		;46a5
L_46A7:
	call cede_sin_sprites		;46a7
	xor a			;46aa
	ld (0e551h),a		;46ab
	ld b,008h		;46ae
L_46B0:
	ld a,(0e0b9h)		;46b0   ; la gasolina
	and a			;46b3
	jr z,bandera_l_fin		;46b4   ; acabada
	call cuenta_1		;46b6   ; 1 decima, 10 puntos
	djnz L_46B0		;46b9   ; 8 veces
	ld a,001h		;46bb
	ld (0e551h),a		;46bd   ; la escala en el siguiente
	jr L_46A7		;46c0
bandera_l_fin:		; La gasolina guardada vuelve, sin L ni falta de gasolina; si hay 10 o mas, los colores sin alarma; el indicador, y al paso
	ld hl,(0e0bch)		;46c2
	ld (0e0b8h),hl		;46c5
	xor a			;46c8   ; sin L
	ld (0e0bbh),a		;46c9
	ld (0e0c5h),a		;46cc   ; con gasolina
	ld a,h			;46cf   ; 10 o mas
	cp 00ah		;46d0
	jr c,L_46E4		;46d2
	ld hl,0079ch		;46d4   ; los colores de la gasolina sin alarma
	ld a,0a1h		;46d7
	call 0004dh		;46d9   ; BIOS WRTVRM - Writes data in VRAM
	ld hl,0079dh		;46dc
	ld a,0a1h		;46df
	call 0004dh		;46e1   ; BIOS WRTVRM - Writes data in VRAM
L_46E4:
	call indicador		;46e4   ; el indicador
	jp paso		;46e7   ; al paso
desafio_texto:		; La explicacion de la ronda de desafio en la pagina que se ve: "CHALLENGING STAGE" (fila 8), "NO." y su numero (ronda / 4 + 1, fila 10), el coche rojo y cuantos hay (fila 13), la roca y cuantas hay (fila 16), con sus dos sprites (0x4790), y el marcador
	and 03fh		;46ea   ; el numero: ronda / 4 (A llega corrida dos bits) + 1
	inc a			;46ec
	ld c,000h		;46ed   ; C: decenas
L_46EF:
	cp 00ah		;46ef
	jr c,L_46F8		;46f1
	inc c			;46f3
	sub 00ah		;46f4
	jr L_46EF		;46f6
L_46F8:
	ld b,a			;46f8   ; B: unidades
	ld hl,00400h		;46f9   ; la pagina que se ve
	ld a,(0e08eh)		;46fc
	and a			;46ff
	jr z,L_4705		;4700
	ld hl,01400h		;4702
L_4705:
	push hl			;4705
	ld de,0014eh		;4706   ; fila 10, columna 14
	add hl,de			;4709
	ld a,c			;470a
	and a			;470b
	jr z,L_4716		;470c   ; sin decenas: solo la unidad
	push bc			;470e
	push hl			;470f
	call 0004dh		;4710   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM la decena
	pop hl			;4713
	pop bc			;4714
	inc hl			;4715
L_4716:
	ld a,b			;4716   ; la unidad
	call 0004dh		;4717   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM la unidad
	pop hl			;471a   ; la pagina
	push hl			;471b
	ld de,00104h		;471c   ; fila 8, columna 4: "CHALLENGING STAGE"
	add hl,de			;471f
	ex de,hl			;4720   ; DE: destino
	ld hl,0477ch		;4721   ; el texto
	ld bc,00011h		;4724   ; 17 letras
	call 0005ch		;4727   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;472a
	push hl			;472b
	ld de,0014bh		;472c   ; fila 10, columna 11: "NO."
	add hl,de			;472f
	ex de,hl			;4730   ; DE
	ld hl,0478dh		;4731   ; "NO."
	ld bc,00003h		;4734   ; 3
	call 0005ch		;4737   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;473a
	push hl			;473b
	ld a,(0e0c0h)		;473c   ; los coches rojos: 0xE0C0 / 0x10
	rra			;473f   ; la parte alta...
	rra			;4740
	rra			;4741
	rra			;4742
	and 00fh		;4743   ; ...0-7
	ld de,001aeh		;4745   ; fila 13, columna 14
	add hl,de			;4748   ; + pagina
	call 0004dh		;4749   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	ld a,(0e09ch)		;474c   ; las rocas
	ld c,000h		;474f   ; C: decenas
	cp 00ah		;4751   ; 10 o mas...
	jr c,L_4758		;4753
	inc c			;4755   ; ...una decena
	sub 00ah		;4756
L_4758:
	pop hl			;4758
	ld de,0020eh		;4759   ; fila 16, columna 14
	add hl,de			;475c   ; + pagina
	ld b,a			;475d   ; B: unidades
	ld a,c			;475e   ; sin decenas...
	and a			;475f
	jr z,L_476A		;4760   ; ...solo la unidad
	push hl			;4762
	push bc			;4763
	call 0004dh		;4764   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	pop bc			;4767
	pop hl			;4768
	inc hl			;4769   ; la columna siguiente
L_476A:
	ld a,b			;476a
	call 0004dh		;476b   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	ld hl,04790h		;476e   ; los sprites del coche rojo y la roca
	ld de,0e000h		;4771   ; al principio de la lista
	ld bc,00009h		;4774   ; 2 sprites y el fin
	ldir		;4777   ; LDIR
	jp marcador		;4779   ; el marcador, y vuelve

; ----------------------------------------------------------------------
; DATOS txt_challenging: "CHALLENGING STAGE"
;   0x477c..0x478d  (17 bytes)
DATA_txt_challenging:
	defb 043h,048h,041h,04ch,04ch,045h,04eh,047h,049h,04eh,047h,020h,053h,054h,041h,047h	; 477c  CHALLENGING STAG
	defb 045h	; 478c

; ----------------------------------------------------------------------
; DATOS txt_no: "NO." delante del numero de la ronda de desafio
;   0x478d..0x4790  (3 bytes)
DATA_txt_no:
	defb 04eh,04fh,05dh	; 478d

; ----------------------------------------------------------------------
; DATOS sprites_desafio: Los sprites de la explicacion de la ronda de desafio:
;   el coche rojo (Y 0x63, dibujo 0, color 8), una roca (Y 0x7B, dibujo 0x3C,
;   color 9) y el fin 0xD0
;   0x4790..0x4799  (9 bytes)
DATA_sprites_desafio:
	defb 063h,058h,000h,008h,07bh,058h,03ch,009h,0d0h	; 4790  cX..{X<..

; ======================================================================
; CODIGO 0x4799..0x4af6  (861 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL COCHE DEL JUGADOR Y EL MAPA =====
; ----------------------------------------------------------------------
coche:		; El coche del jugador, siempre en el centro (sprite Y 0x57, X 0x58, color 5): cada dos pasos gira un paso de 4 (12 dibujos) hacia el rumbo 0xE091 por el lado corto; lee el mando, acelera o frena, y mueve el mapa en su rumbo
	ld a,(0e087h)		;4799   ; un paso de cada dos...
	rra			;479c
	jr nc,L_47CD		;479d   ; ...el dibujo gira
	ld a,(0e0abh)		;479f
	ld c,a			;47a2
	ld a,(0e091h)		;47a3   ; el dibujo que toca: rumbo * 12
	and 003h		;47a6
	ld b,a			;47a8   ; ...* 12, los dibujos de ese rumbo...
	add a,a			;47a9
	add a,b			;47aa
	add a,a			;47ab
	add a,a			;47ac
	sub c			;47ad   ; ...menos el de ahora
	jr z,L_47CD		;47ae   ; ya mira a su rumbo
	jr nc,L_47B4		;47b0
	add a,030h		;47b2   ; la diferencia, de 0 a 0x2F
L_47B4:
	cp 018h		;47b4   ; menos de media vuelta: gira de un lado; si no, del otro
	jr c,L_47C2		;47b6
	ld a,c			;47b8   ; un paso atras...
	sub 004h		;47b9
	jr nc,L_47CA		;47bb
	ld a,02ch		;47bd   ; ...del 0 al 0x2C
	jp L_47CA		;47bf
L_47C2:
	ld a,c			;47c2   ; un paso adelante...
	add a,004h		;47c3
	cp 030h		;47c5
	jr c,L_47CA		;47c7
	xor a			;47c9   ; ...del 0x2C al 0
L_47CA:
	ld (0e0abh),a		;47ca
L_47CD:
	ld a,(0e0abh)		;47cd   ; el sprite del coche en la lista
	ld hl,(0e094h)		;47d0
	ld (hl),057h		;47d3   ; Y
	inc hl			;47d5
	ld (hl),058h		;47d6   ; X
	inc hl			;47d8
	ld (hl),a			;47d9   ; dibujo
	inc hl			;47da
	ld (hl),005h		;47db   ; color 5
	inc hl			;47dd
	ld (0e094h),hl		;47de
	ld bc,00101h		;47e1   ; la casilla bajo el coche: 0xE08F/0xE090 mas el medio paso de 0xE089/0xE08B
	ld a,(0e089h)		;47e4   ; el paso fino X, con signo
	bit 7,a		;47e7
	jr z,L_47EE		;47e9
	neg		;47eb   ; en negativo: la casilla de la izquierda
	dec b			;47ed
L_47EE:
	sub 00ah		;47ee   ; fuera del centro (+-10)
	ld e,a			;47f0
	ld a,(0e08bh)		;47f1   ; el paso fino Y
	bit 7,a		;47f4
	jr z,L_47FB		;47f6
	neg		;47f8   ; en negativo: la de arriba
	dec c			;47fa
L_47FB:
	sub 00ah		;47fb   ; fuera del centro (+-10)
	ld d,a			;47fd   ; D: la Y fina
	ld hl,0e08fh		;47fe   ; la columna del coche...
	ld a,(hl)			;4801   ; la columna...
	add a,b			;4802   ; ...+1 si la X fina pasa de +10, -1 si de -10
	ld (0e0a3h),a		;4803   ; ...que se ve en el radar
	ld b,a			;4806   ; B
	inc hl			;4807   ; la fila
	ld a,(hl)			;4808   ; la fila...
	add a,c			;4809
	ld (0e0a4h),a		;480a   ; ...tambien
	ld l,a			;480d   ; L = fila
	ld h,b			;480e   ; H = columna
	call mando_coche		;480f   ; el mando
	ld a,(0e091h)		;4812   ; contra la pared: busca otro rumbo
	call rumbo_libre		;4815   ; ante pared, otro
	ld hl,(0e092h)		;4818   ; la velocidad 0xE092: sube 0x10 hasta 0xE0C3/0xE0C4; con 0xE0C5 baja 8 hasta 0xC0
	ld a,(0e0c5h)		;481b   ; sin gasolina: frena
	and a			;481e
	jr nz,L_4838		;481f
	ld a,(0e0c4h)		;4821   ; la maxima de la ronda
	cp h			;4824   ; la parte alta...
	jr nz,L_482F		;4825
	ld a,(0e0c3h)		;4827   ; ...y la baja...
	cp l			;482a
	jr z,L_4848		;482b   ; ...ya en la maxima
	jr c,L_4848		;482d
L_482F:
	ld de,00010h		;482f   ; acelera
	add hl,de			;4832
	ld (0e092h),hl		;4833   ; guardada
	jr L_4848		;4836
L_4838:
	ld a,h			;4838   ; sin gasolina: frena
	and a			;4839
	jr nz,L_4841		;483a
	ld a,l			;483c   ; 0x00C0 como minimo
	cp 0c0h		;483d
	jr c,L_4848		;483f
L_4841:
	ld de,0fff8h		;4841   ; frena
	add hl,de			;4844
	ld (0e092h),hl		;4845   ; guardada
L_4848:
	ex de,hl			;4848   ; por rumbo: 0 arriba (0x48B3), 1 derecha (0x4965), 2 abajo (0x490D), 3 izquierda (aqui)
	ld a,(0e091h)		;4849   ; el rumbo
	and 003h		;484c
	jp z,avanza_arriba		;484e
	dec a			;4851   ; 1: derecha
	jp z,avanza_derecha		;4852
	dec a			;4855   ; 2: abajo
	jp z,avanza_abajo		;4856
	ld a,(0e08bh)		;4859   ; rumbo 3, izquierda: el paso fino 0xE088 baja; al pasar de casilla, la ventana se corre a la derecha y entra la columna de la izquierda (0xEF00)
	ld c,a			;485c
	and a			;485d
	ld a,00ch		;485e   ; el paso fino Y se centra: +12 o -12...
	jp p,L_4865		;4860
	ld a,0f4h		;4863
L_4865:
	ld (0e08bh),a		;4865   ; el paso fino Y centrado
	sub c			;4868   ; ...y lo que se ha movido...
	neg		;4869   ; lo que se movio en Y (el centrado)...
	ld (0e097h),a		;486b   ; ...corre a los coches rojos
	call corre_y		;486e
	ld hl,(0e088h)		;4871   ; X menos la velocidad
	and a			;4874   ; sin acarreo para restar
	ld a,h			;4875   ; la parte alta de antes
	sbc hl,de		;4876   ; X - velocidad
	ld (0e088h),hl		;4878   ; guardada
	sub h			;487b   ; lo que se ha movido en X...
	ld (0e096h),a		;487c
	call corre_x		;487f   ; ...corre a los coches rojos
	ld a,h			;4882   ; aun en la casilla (-0x14 o mas)
	add a,014h		;4883
	ret p			;4885
	add a,004h		;4886   ; en la de la izquierda: +0x18
	ld (0e089h),a		;4888
	ld hl,0e08dh		;488b   ; los patrones finos: 3 caracteres
	inc (hl)			;488e   ; 3 caracteres...
	inc (hl)			;488f
	inc (hl)			;4890   ; ...de patron fino
	ld hl,0e08fh		;4891   ; una columna menos
	dec (hl)			;4894   ; la columna del coche
	ld hl,0f280h		;4895   ; la ventana se corre 3 caracteres a la derecha
	ld de,0f283h		;4898   ; hasta el final de la ventana (0xF283)...
	ld bc,00381h		;489b   ; ...todo menos los 3 ultimos
	lddr		;489e   ; corrido 3 a la derecha
	ld hl,0e08fh		;48a0   ; la nueva columna de la izquierda: 4 casillas antes
	ld a,(hl)			;48a3   ; la columna - 4...
	sub 004h		;48a4
	ld c,a			;48a6
	inc hl			;48a7
	ld a,(hl)			;48a8   ; ...y la fila - 4
	sub 004h		;48a9
	ld l,a			;48ab
	ld h,c			;48ac   ; H columna, L fila
	ld de,0ef00h		;48ad   ; en la columna 0 de la ventana
	jp pinta_columna		;48b0   ; pinta 10 casillas hacia abajo
avanza_arriba:		; Rumbo 0: el paso fino 0xE08A baja (y el de 0xE089 se centra a +-12); al pasar de casilla, la ventana 0xEF00 baja una fila de casillas (3 filas de 30) y entra arriba la nueva
	ld a,(0e089h)		;48b3   ; rumbo 0: el paso fino X se centra
	ld c,a			;48b6   ; el paso fino X
	and a			;48b7
	ld a,00ch		;48b8   ; +12...
	jp p,L_48BF		;48ba
	ld a,0f4h		;48bd   ; ...o -12
L_48BF:
	ld (0e089h),a		;48bf   ; centrado
	sub c			;48c2   ; lo que se movio en X...
	neg		;48c3
	ld (0e096h),a		;48c5   ; ...lo corre en los rojos
	call corre_x		;48c8
	ld hl,(0e08ah)		;48cb   ; Y menos la velocidad
	and a			;48ce   ; sin acarreo
	ld a,h			;48cf   ; la parte alta de antes
	sbc hl,de		;48d0   ; Y - velocidad
	ld (0e08ah),hl		;48d2   ; guardada
	sub h			;48d5   ; lo que se movio en Y...
	ld (0e097h),a		;48d6
	call corre_y		;48d9   ; ...lo corre en los rojos
	ld a,h			;48dc   ; aun en la casilla
	add a,014h		;48dd
	ret p			;48df
	add a,004h		;48e0   ; en la de arriba
	ld (0e08bh),a		;48e2   ; el paso fino de la casilla nueva
	ld hl,0e08ch		;48e5
	inc (hl)			;48e8   ; 3 filas...
	inc (hl)			;48e9
	inc (hl)			;48ea   ; ...de patron fino
	ld hl,0e090h		;48eb   ; una fila menos
	dec (hl)			;48ee   ; la fila del coche
	ld hl,0f229h		;48ef   ; la ventana baja 3 filas (0x5A bytes)
	ld de,0f283h		;48f2   ; hasta el final de la ventana...
	ld bc,0032ah		;48f5   ; ...todo menos las 3 ultimas filas
	lddr		;48f8   ; bajado 3 filas
	ld hl,0e08fh		;48fa   ; la nueva fila de arriba: 4 casillas antes
	ld a,(hl)			;48fd   ; la columna - 4...
	sub 004h		;48fe
	ld c,a			;4900
	inc hl			;4901
	ld a,(hl)			;4902   ; ...y la fila - 4
	sub 004h		;4903
	ld l,a			;4905
	ld h,c			;4906
	ld de,0ef00h		;4907   ; en la fila 0 de la ventana
	jp pinta_fila		;490a   ; pinta 10 casillas a la derecha
avanza_abajo:		; Rumbo 2: el paso fino 0xE08A sube; al pasar de casilla, la ventana sube 3 filas y entra abajo la nueva (en 0xF22A)
	ld a,(0e089h)		;490d   ; el paso fino X
	ld c,a			;4910
	and a			;4911
	ld a,00ch		;4912   ; +12...
	jp p,L_4919		;4914
	ld a,0f4h		;4917   ; ...o -12
L_4919:
	ld (0e089h),a		;4919   ; centrado
	sub c			;491c   ; lo que se movio en X...
	neg		;491d
	ld (0e096h),a		;491f   ; ...a los rojos
	call corre_x		;4922
	ld hl,(0e08ah)		;4925   ; Y mas la velocidad
	ld a,h			;4928   ; la parte alta de antes
	add hl,de			;4929   ; Y + velocidad
	ld (0e08ah),hl		;492a   ; guardada
	sub h			;492d   ; lo que se movio en Y...
	ld (0e097h),a		;492e
	call corre_y		;4931   ; ...a los rojos
	ld a,h			;4934   ; aun en la casilla (menos de 0x15)
	sub 015h		;4935
	ret m			;4937
	sub 003h		;4938   ; en la de abajo: -0x18
	ld (0e08bh),a		;493a   ; el paso fino de la casilla nueva
	ld hl,0e08ch		;493d
	dec (hl)			;4940   ; 3 filas menos de patron fino
	dec (hl)			;4941
	dec (hl)			;4942
	ld hl,0e090h		;4943   ; una fila mas
	inc (hl)			;4946   ; la fila del coche
	ld hl,0ef5ah		;4947   ; la ventana sube 3 filas
	ld de,0ef00h		;494a   ; desde el principio de la ventana...
	ld bc,0032ah		;494d   ; ...todo menos las 3 primeras filas
	ldir		;4950   ; subido 3 filas
	ld hl,0e08fh		;4952   ; la nueva fila de abajo: 5 casillas despues
	ld a,(hl)			;4955   ; la columna - 4...
	sub 004h		;4956
	ld c,a			;4958
	inc hl			;4959
	ld a,(hl)			;495a   ; ...y la fila + 5
	add a,005h		;495b
	ld l,a			;495d
	ld h,c			;495e
	ld de,0f22ah		;495f   ; en la fila 27 de la ventana
	jp pinta_fila		;4962   ; pinta 10 casillas a la derecha
avanza_derecha:		; Rumbo 1: el paso fino 0xE088 sube (y el de 0xE08B se centra a +-12); al pasar de casilla, la ventana se corre 3 caracteres a la izquierda y entra la columna de la derecha (0xEF1B)
	ld a,(0e08bh)		;4965   ; el paso fino Y
	ld c,a			;4968
	and a			;4969
	ld a,00ch		;496a   ; +12...
	jp p,L_4971		;496c
	ld a,0f4h		;496f   ; ...o -12
L_4971:
	ld (0e08bh),a		;4971   ; centrado
	sub c			;4974   ; lo que se movio en Y...
	neg		;4975
	ld (0e097h),a		;4977   ; ...a los rojos
	call corre_y		;497a
	ld hl,(0e088h)		;497d   ; X mas la velocidad
	ld a,h			;4980   ; la parte alta de antes
	add hl,de			;4981   ; X + velocidad
	ld (0e088h),hl		;4982   ; guardada
	sub h			;4985   ; lo que se movio en X...
	ld (0e096h),a		;4986
	call corre_x		;4989   ; ...a los rojos
	ld a,h			;498c   ; aun en la casilla
	sub 015h		;498d
	ret m			;498f
	sub 003h		;4990   ; en la de la derecha
	ld (0e089h),a		;4992   ; el paso fino de la casilla nueva
	ld hl,0e08dh		;4995
	dec (hl)			;4998   ; 3 caracteres menos de patron fino
	dec (hl)			;4999
	dec (hl)			;499a
	ld hl,0e08fh		;499b   ; una columna mas
	inc (hl)			;499e   ; la columna del coche
	ld hl,0ef03h		;499f   ; la ventana se corre 3 caracteres a la izquierda
	ld de,0ef00h		;49a2   ; desde el principio de la ventana...
	ld bc,00381h		;49a5   ; ...todo menos los 3 primeros
	ldir		;49a8   ; corrido 3 a la izquierda
	ld hl,0e08fh		;49aa   ; la nueva columna de la derecha: 5 casillas despues
	ld a,(hl)			;49ad   ; la columna + 5...
	add a,005h		;49ae
	ld c,a			;49b0
	inc hl			;49b1
	ld a,(hl)			;49b2   ; ...y la fila - 4
	sub 004h		;49b3
	ld l,a			;49b5
	ld h,c			;49b6
	ld de,0ef1bh		;49b7   ; en la columna 27 de la ventana
	jp pinta_columna		;49ba   ; pinta 10 casillas hacia abajo
mando_coche:		; El mando: un boton (fuera de las rondas de desafio, y con gasolina 0xE0B9 > 3) suelta humo: 3 de gasolina y 0xE0A7 = 3; cada direccion pulsada pide ese rumbo (0x4A0C)
	push hl			;49bd
	push de			;49be
	call lee_mando		;49bf   ; el mando en C
	ld a,(0e0b0h)		;49c2   ; en las de desafio no hay humo
	cpl			;49c5   ; desafio: sin humo
	and 003h		;49c6
	jr z,L_49EC		;49c8
	ld a,c			;49ca   ; algun boton
	cpl			;49cb   ; los pulsados a 1
	and 0f0h		;49cc
	jr z,L_49EC		;49ce   ; ningun boton
	ld a,(0e0a7h)		;49d0   ; ya echando humo
	and a			;49d3
	jr nz,L_49EC		;49d4   ; ya echando humo
	ld a,(0e0b9h)		;49d6   ; sin humo si queda poco: el humo cuesta 3
	sub 003h		;49d9
	jr c,L_49EC		;49db   ; 3 o menos: no
	jr z,L_49EC		;49dd   ; exactamente 3: no
	ld (0e0b9h),a		;49df   ; 3 menos
	push bc			;49e2
	call indicador		;49e3   ; el indicador
	pop bc			;49e6
	ld a,003h		;49e7   ; 3 nubes
	ld (0e0a7h),a		;49e9   ; 3 nubes
L_49EC:
	ld b,c			;49ec   ; B: el mando
	ld c,000h		;49ed   ; C = 0: arriba
	bit 0,b		;49ef   ; arriba: rumbo 0
	call z,pide_rumbo		;49f1   ; pulsado: se pide
	ld c,002h		;49f4
	bit 1,b		;49f6   ; abajo: rumbo 2
	call z,pide_rumbo		;49f8   ; pulsado: se pide
	ld c,003h		;49fb
	bit 2,b		;49fd   ; izquierda: rumbo 3
	call z,pide_rumbo		;49ff   ; pulsado: se pide
	ld c,001h		;4a02
	bit 3,b		;4a04   ; derecha: rumbo 1
	call z,pide_rumbo		;4a06   ; pulsado: se pide
	pop de			;4a09
	pop hl			;4a0a   ; HL
	ret			;4a0b
pide_rumbo:		; Una direccion pulsada (C): si es el rumbo o su contrario se toma sin mas; si es de lado, solo cerca del centro de la casilla (paso fino < 5) y si la casilla de ese lado esta libre
	inc sp			;4a0c   ; se salta la vuelta a 0x49BD...
	inc sp			;4a0d
	ld a,(0e091h)		;4a0e   ; el mismo rumbo...
	cp c			;4a11
	jr z,L_4A2C		;4a12
	xor 002h		;4a14   ; ...o el contrario...
	cp c			;4a16
	jr z,L_4A2C		;4a17   ; ...se toma sin mas
	pop de			;4a19   ; DE: el paso fino de la pila
	push de			;4a1a
	dec sp			;4a1b   ; la vuelta, otra vez
	dec sp			;4a1c
	ld a,d			;4a1d
	cp 005h		;4a1e   ; lejos del centro: no se gira
	ret nc			;4a20
	ld a,e			;4a21
	cp 005h		;4a22
	ret nc			;4a24
	push bc			;4a25
	call casilla_vecina		;4a26   ; la casilla de ese lado
	pop bc			;4a29
	ret c			;4a2a   ; pared: no
	pop hl			;4a2b   ; libre: se quita la vuelta...
L_4A2C:
	pop de			;4a2c   ; ...y se vuelve al que llamo a 0x49BD
	pop hl			;4a2d
L_4A2E:
	ld a,c			;4a2e   ; el rumbo nuevo
	and 003h		;4a2f
	ld (0e091h),a		;4a31
	ret			;4a34
rumbo_libre:		; Ante una pared, cerca del centro de la casilla: prueba girar a la derecha, a la izquierda y, si no, media vuelta
	ld c,a			;4a35   ; C: el rumbo
	ld a,e			;4a36   ; lejos del centro: sigue
	cp 005h		;4a37
	ret nc			;4a39
	ld a,d			;4a3a   ; la otra
	cp 005h		;4a3b
	ret nc			;4a3d
	ld d,h			;4a3e   ; la casilla
	ld e,l			;4a3f
	call casilla_vecina		;4a40   ; de frente
	jr nc,L_4A2E		;4a43   ; libre: ese
	ld h,d			;4a45
	ld l,e			;4a46
	inc c			;4a47   ; a la derecha
	call casilla_vecina		;4a48   ; a la derecha
	jr nc,L_4A2E		;4a4b   ; libre
	inc c			;4a4d   ; media vuelta...
	inc c			;4a4e   ; ...no: a la izquierda (+3)
	ld h,d			;4a4f
	ld l,e			;4a50
	call casilla_vecina		;4a51   ; a la izquierda
	jr nc,L_4A2E		;4a54   ; libre
	dec c			;4a56   ; media vuelta
	jp L_4A2E		;4a57   ; tomado
casilla_vecina:		; La casilla de al lado (H columna, L fila) en el rumbo C: acarreo = pared (0x4B86)
	ld a,c			;4a5a
	and 003h		;4a5b
	jr z,L_4A69		;4a5d   ; 0: arriba
	dec a			;4a5f
	jr z,L_4A6D		;4a60   ; 1: derecha
	dec a			;4a62
	jr z,L_4A71		;4a63   ; 2: abajo
	dec h			;4a65   ; 3: izquierda
	jp es_pared		;4a66
L_4A69:
	dec l			;4a69
	jp es_pared		;4a6a
L_4A6D:
	inc h			;4a6d
	jp es_pared		;4a6e
L_4A71:
	inc l			;4a71
	jp es_pared		;4a72
pinta_fila:		; Diez casillas seguidas a lo ancho (H sube) en la ventana DE (cada casilla, 3 caracteres)
	ld b,00ah		;4a75   ; 10 casillas
L_4A77:
	call pinta_casilla		;4a77
	inc h			;4a7a   ; la siguiente columna...
	ld a,e			;4a7b   ; ...3 caracteres mas alla
	add a,003h		;4a7c
	ld e,a			;4a7e
	jr nc,L_4A82		;4a7f
	inc d			;4a81
L_4A82:
	djnz L_4A77		;4a82
	ret			;4a84
pinta_columna:		; Diez casillas seguidas a lo alto (L sube) en la ventana DE (cada casilla, 3 filas de 30)
	ld b,00ah		;4a85   ; 10 casillas
L_4A87:
	call pinta_casilla		;4a87
	inc l			;4a8a   ; la siguiente fila...
	ld a,e			;4a8b   ; ...3 filas mas abajo
	add a,05ah		;4a8c
	ld e,a			;4a8e
	jr nc,L_4A92		;4a8f
	inc d			;4a91
L_4A92:
	djnz L_4A87		;4a92
	ret			;4a94
pinta_casilla:		; Una casilla (H columna, L fila) como 3x3 caracteres en la ventana DE: su forma sale de 0xE600 (el mapa, 32 por fila) o de 0xED20 (la columna -1); fuera del mapa, la forma 0x87
	push bc			;4a95
	push de			;4a96
	push hl			;4a97
	ld a,h			;4a98   ; la columna
	cp 020h		;4a99
	jr c,L_4AB2		;4a9b
	inc a			;4a9d   ; la -1 (0xFF)
	jr nz,L_4ACA		;4a9e
	ld a,l			;4aa0   ; la fila: 56 o mas, fuera
	cp 039h		;4aa1
	jr nc,L_4ACA		;4aa3
	ld hl,0ed20h		;4aa5   ; la columna -1: 0xED20 + fila
	add a,l			;4aa8   ; + fila
	ld l,a			;4aa9
	ld a,000h		;4aaa
	adc a,h			;4aac
	ld h,a			;4aad
	ld a,(hl)			;4aae   ; la forma
	jp L_4ACC		;4aaf
L_4AB2:
	ld c,a			;4ab2   ; columnas 0-31
	ld a,l			;4ab3
	cp 039h		;4ab4
	jr nc,L_4ACA		;4ab6
	ld h,000h		;4ab8   ; 0xE600 + fila * 32 + columna
	add hl,hl			;4aba   ; fila * 32...
	add hl,hl			;4abb
	add hl,hl			;4abc
	add hl,hl			;4abd
	add hl,hl			;4abe
	ld a,c			;4abf
	add a,l			;4ac0   ; ...+ columna
	ld l,a			;4ac1
	ld bc,0e600h		;4ac2
	add hl,bc			;4ac5
	ld a,(hl)			;4ac6   ; la forma
	jp L_4ACC		;4ac7
L_4ACA:
	ld a,087h		;4aca   ; fuera: todo carretera
L_4ACC:
	ld hl,04af6h		;4acc   ; la forma: 0x4AF6 + su desplazamiento
	add a,l			;4acf   ; + forma
	ld l,a			;4ad0
	ld a,000h		;4ad1
	adc a,h			;4ad3
	ld h,a			;4ad4
	ld bc,00003h		;4ad5   ; la fila de arriba
	ldir		;4ad8   ; los 3 de arriba
	ld a,e			;4ada   ; la fila siguiente de la ventana: +30
	add a,01bh		;4adb
	ld e,a			;4add
	ld a,000h		;4ade
	adc a,d			;4ae0
	ld d,a			;4ae1
	ld c,003h		;4ae2   ; la del medio
	ldir		;4ae4   ; los 3 del medio
	ld a,e			;4ae6
	add a,01bh		;4ae7
	ld e,a			;4ae9
	ld a,000h		;4aea
	adc a,d			;4aec
	ld d,a			;4aed
	ld c,003h		;4aee   ; la de abajo
	ldir		;4af0   ; los 3 de abajo
	pop hl			;4af2   ; HL, DE y BC como estaban
	pop de			;4af3
	pop bc			;4af4
	ret			;4af5

; ----------------------------------------------------------------------
; DATOS formas: Las 16 formas de casilla, 9 caracteres cada una (3 filas de
;   3): segun las paredes de la casilla y de sus vecinas de arriba, arriba a
;   la derecha y derecha (0x4BB7)
;   0x4af6..0x4b86  (144 bytes)
DATA_formas:
	defb 08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,080h,08ch,08ch,081h,08ch	; 4af6  ................
	defb 08ch,081h,08ch,08ch,082h,08ch,08ch,08ch,08ch,08ch,08ch,08ch,08ch,081h,08ch,08ch	; 4b06  ................
	defb 081h,08ch,08ch,081h,085h,085h,087h,08ch,08ch,08ch,08ch,08ch,08ch,085h,085h,08eh	; 4b16  ................
	defb 08ch,08ch,081h,08ch,08ch,081h,085h,085h,085h,08ch,08ch,08ch,08ch,08ch,08ch,085h	; 4b26  ................
	defb 085h,08eh,08ch,08ch,081h,08ch,08ch,081h,08dh,08dh,086h,084h,084h,089h,084h,084h	; 4b36  ................
	defb 089h,08dh,08dh,08dh,084h,084h,084h,084h,084h,084h,08dh,08dh,086h,084h,084h,089h	; 4b46  ................
	defb 084h,084h,089h,08dh,08dh,08fh,084h,084h,084h,084h,084h,084h,084h,084h,089h,084h	; 4b56  ................
	defb 084h,089h,084h,084h,089h,084h,084h,08ah,084h,084h,084h,084h,084h,084h,084h,084h	; 4b66  ................
	defb 088h,084h,084h,089h,084h,084h,089h,084h,084h,084h,084h,084h,084h,084h,084h,084h	; 4b76  ................

; ======================================================================
; CODIGO 0x4b86..0x4c5a  (212 bytes)
; ======================================================================


es_pared:		; El bit de la casilla (H columna 0-31, L fila 0-55) en el laberinto de la ronda: 0x7C00 + 0x100 * ((ronda >> 2) & 3), 4 bytes por fila; acarreo = pared o fuera
	push bc			;4b86
	ld bc,07c00h		;4b87   ; B = 0x7C: los laberintos
	ld a,l			;4b8a
	cp 038h		;4b8b   ; fila 56 o mas: fuera
	jr nc,L_4BB4		;4b8d
	add a,a			;4b8f   ; 4 bytes por fila
	add a,a			;4b90   ; * 4
	ld c,a			;4b91
	ld a,h			;4b92   ; columna 32 o mas: fuera
	cp 020h		;4b93
	jr nc,L_4BB4		;4b95
	rra			;4b97   ; el byte: columna / 8
	rra			;4b98
	rra			;4b99
	and 003h		;4b9a   ; 0-3
	or c			;4b9c   ; + fila * 4
	ld c,a			;4b9d
	ld a,(0e0b0h)		;4b9e   ; el laberinto de la ronda
	rra			;4ba1   ; bits 2-3...
	rra			;4ba2
	and 003h		;4ba3   ; ...0-3
	or b			;4ba5   ; 0x7C + laberinto
	ld b,a			;4ba6
	ld a,(bc)			;4ba7   ; el byte del laberinto
	push af			;4ba8
	ld a,h			;4ba9   ; el bit: columna & 7...
	and 007h		;4baa   ; la columna & 7...
	inc a			;4bac   ; ...+ 1 desplazamientos
	ld b,a			;4bad
	pop af			;4bae
L_4BAF:
	add a,a			;4baf   ; ...sale por la izquierda al acarreo
	djnz L_4BAF		;4bb0   ; el bit, al acarreo
	pop bc			;4bb2   ; BC como estaba
	ret			;4bb3
L_4BB4:
	scf			;4bb4   ; fuera: pared
	pop bc			;4bb5
	ret			;4bb6
vecinas:		; Los bits de pared de la casilla, la de arriba, la de arriba a la derecha y la de la derecha, en los bits 3-0 de C
	ld c,000h		;4bb7   ; la casilla
	call es_pared		;4bb9
	rl c		;4bbc
	dec l			;4bbe   ; la de arriba
	call es_pared		;4bbf
	rl c		;4bc2
	inc h			;4bc4   ; la de arriba a la derecha
	call es_pared		;4bc5
	rl c		;4bc8
	inc l			;4bca   ; la de la derecha
	call es_pared		;4bcb
	rl c		;4bce
	ret			;4bd0
monta_mapa:		; El mapa de formas de la ronda: 32 x 57 casillas en 0xE600 (forma * 9) y la columna -1 en 0xED20
	ld de,0e600h		;4bd1   ; el mapa de formas
	ld hl,00000h		;4bd4   ; desde la columna 0, fila 0
L_4BD7:
	push hl			;4bd7   ; la casilla
	call vecinas		;4bd8   ; sus vecinas
	pop hl			;4bdb   ; H y L como estaban
	ld a,c			;4bdc   ; forma * 9: su desplazamiento en 0x4AF6
	add a,a			;4bdd
	add a,a			;4bde
	add a,a			;4bdf
	add a,c			;4be0
	ld (de),a			;4be1   ; al mapa
	inc de			;4be2   ; la siguiente
	inc h			;4be3   ; 32 columnas
	ld a,h			;4be4
	cp 020h		;4be5
	jr nz,L_4BD7		;4be7
	ld h,000h		;4be9   ; columna 0
	inc l			;4beb   ; 57 filas
	ld a,l			;4bec
	cp 039h		;4bed
	jr nz,L_4BD7		;4bef
	ld hl,0ff00h		;4bf1   ; la columna -1 (0xED20)
L_4BF4:
	push hl			;4bf4   ; la casilla de la columna -1
	call vecinas		;4bf5   ; sus vecinas
	pop hl			;4bf8
	ld a,c			;4bf9   ; * 9
	add a,a			;4bfa
	add a,a			;4bfb
	add a,a			;4bfc
	add a,c			;4bfd
	ld (de),a			;4bfe   ; a 0xED20 + fila
	inc de			;4bff
	inc l			;4c00   ; la fila siguiente
	ld a,l			;4c01   ; 57 filas
	cp 039h		;4c02
	jr nz,L_4BF4		;4c04
	ret			;4c06
empieza_mapa:		; El coche en la casilla (15, 50), sin paso fino ni velocidad; el mapa de formas y la ventana 0xEF00 llena: 10 filas de 10 casillas alrededor
	ld hl,0f400h		;4c07   ; X e Y: centrados en -12
	ld (0e088h),hl		;4c0a
	ld (0e08ah),hl		;4c0d
	ld hl,0320fh		;4c10   ; casilla: columna 15, fila 50
	ld (0e08fh),hl		;4c13
	ld hl,00000h		;4c16   ; parado
	ld (0e092h),hl		;4c19
	call monta_mapa		;4c1c
	ld b,00ah		;4c1f   ; 10 filas de la ventana...
	ld de,0ef00h		;4c21
	ld hl,00b2eh		;4c24   ; ...desde la casilla (11, 46)
L_4C27:
	push hl			;4c27
	push de			;4c28
	push bc			;4c29
	call pinta_fila		;4c2a
	pop bc			;4c2d
	pop de			;4c2e
	ld hl,0005ah		;4c2f   ; la siguiente fila de casillas: 3 filas de 30
	add hl,de			;4c32
	ex de,hl			;4c33
	pop hl			;4c34
	inc l			;4c35   ; una fila mas abajo
	djnz L_4C27		;4c36
	ret			;4c38
coches_empiezan:		; La tregua 0xE09D = 0x70 y los coches rojos de la ronda (0xE0C0 bytes de 0x4C5A) en 0xE300, el resto a cero
	ld a,070h		;4c39   ; tregua: 112 pasos
	ld (0e09dh),a		;4c3b
	ld hl,0e300h		;4c3e   ; los 7 coches a cero
	ld de,0e301h		;4c41   ; 112 bytes...
	ld bc,0006fh		;4c44
	ld (hl),000h		;4c47   ; ...a 0
	ldir		;4c49
	ld hl,04c5ah		;4c4b   ; los de la ronda, de la tabla
	ld de,0e300h		;4c4e
	ld a,(0e0c0h)		;4c51   ; 0x10 por coche
	ld c,a			;4c54
	ld b,000h		;4c55
	ldir		;4c57   ; copiados
	ret			;4c59

; ----------------------------------------------------------------------
; DATOS coches_salida: Los 7 coches rojos al empezar (0x10 bytes, como en
;   0xE300): estado 1, espera 0x70; los 5 primeros abajo (fila 0x34, columnas
;   15, 17, 13, 19, 11) hacia arriba; los 2 ultimos arriba (fila 2) hacia
;   abajo, dibujo 0x24; todos de color 6
;   0x4c5a..0x4cca  (112 bytes)
DATA_coches_salida:
	defb 001h,070h,004h,000h,00ch,00fh,000h,00ch,034h,058h,000h,09fh,000h,000h,006h,000h	; 4c5a  .p......4X......
	defb 001h,070h,004h,000h,00ch,011h,000h,00ch,034h,088h,000h,09fh,000h,000h,006h,000h	; 4c6a  .p......4.......
	defb 001h,070h,004h,000h,00ch,00dh,000h,00ch,034h,028h,000h,09fh,000h,000h,006h,000h	; 4c7a  .p......4(......
	defb 001h,070h,004h,000h,00ch,013h,000h,00ch,034h,0b8h,000h,09fh,000h,000h,006h,000h	; 4c8a  .p......4.......
	defb 001h,070h,004h,000h,00ch,00bh,000h,00ch,034h,0f8h,0ffh,09fh,000h,000h,006h,000h	; 4c9a  .p......4.......
	defb 001h,070h,004h,000h,00ch,00fh,000h,00ch,002h,058h,000h,0efh,0fbh,024h,006h,002h	; 4caa  .p.......X...$..
	defb 001h,070h,004h,000h,00ch,011h,000h,00ch,002h,088h,000h,0efh,0fbh,024h,006h,002h	; 4cba  .p...........$..

; ======================================================================
; CODIGO 0x4cca..0x4da7  (221 bytes)
; ======================================================================


lee_mando:		; El mando 1 (PSG R15 = 0x8F, R14) y el teclado juntos en C, 0 = pulsado: bit 0 arriba, 1 abajo, 2 izquierda, 3 derecha, 4 boton A o X, 5 boton B o Z, 7 espacio
	ld a,00fh		;4cca
	ld e,08fh		;4ccc   ; R15 = 0x8F: el mando del puerto 1
	call 00093h		;4cce   ; BIOS WRTPSG - Writes data to PSG-register
	ld a,00eh		;4cd1   ; RDPSG R14
	call 00096h		;4cd3   ; BIOS RDPSG - Reads value from PSG-register
	or 0c0h		;4cd6   ; los bits 6 y 7 a 1
	ld c,a			;4cd8
	ld a,008h		;4cd9   ; fila 8: derecha, abajo, arriba, izquierda... espacio
	call snsmat		;4cdb
	rla			;4cde   ; derecha (bit 7)
	jr c,L_4CE3		;4cdf
	res 3,c		;4ce1
L_4CE3:
	rla			;4ce3   ; abajo (bit 6)
	jr c,L_4CE8		;4ce4
	res 1,c		;4ce6
L_4CE8:
	rla			;4ce8   ; arriba (bit 5)
	jr c,L_4CED		;4ce9
	res 0,c		;4ceb
L_4CED:
	rla			;4ced   ; izquierda (bit 4)
	jr c,L_4CF2		;4cee
	res 2,c		;4cf0
L_4CF2:
	and 010h		;4cf2   ; espacio (bit 0)
	jr nz,L_4CF8		;4cf4
	res 7,c		;4cf6
L_4CF8:
	ld a,005h		;4cf8   ; fila 5: Z y X
	call snsmat		;4cfa
	rla			;4cfd   ; Z (bit 7)
	jr c,L_4D02		;4cfe
	res 5,c		;4d00
L_4D02:
	rla			;4d02   ; X (bit 5)
	rla			;4d03
	ret c			;4d04
	res 4,c		;4d05
	ret			;4d07
snsmat:		; SNSMAT sin tocar BC
	push bc			;4d08
	call 00141h		;4d09   ; BIOS SNSMAT - Returns the value of the specified line from the keyboard matrix | SNSMAT
	pop bc			;4d0c
	ret			;4d0d
inicia_vdp:		; R0-R7 de 0x4DA7 (SCREEN 1: nombres 0x0400, colores 0x0780, patrones 0x0800, sprites 0x0700/0x3000); colores de 0x4DAF; los patrones de las letras (0x60DA y tres veces 0x619A) en 0x0800 y 0x1800; los sprites a 0x3000
	ld hl,04da7h		;4d0e
	ld bc,00800h		;4d11   ; 8 registros, desde el 0
L_4D14:
	push bc			;4d14   ; el contador y el registro
	ld b,(hl)			;4d15   ; el valor
	call 00047h		;4d16   ; BIOS WRTVDP - Writes data in the VDP-register | WRTVDP
	pop bc			;4d19   ; B: los que quedan
	inc hl			;4d1a
	inc c			;4d1b   ; el registro siguiente
	djnz L_4D14		;4d1c
	ld hl,04dafh		;4d1e   ; la tabla de colores
	ld de,00780h		;4d21   ; en 0x0780
	ld bc,00020h		;4d24   ; 32 grupos
	call 0005ch		;4d27   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e000h		;4d2a   ; 0xE000-0xE7FF a cero
	ld de,0e001h		;4d2d
	ld (hl),000h		;4d30   ; a 0
	ld bc,007ffh		;4d32   ; 2 KB
	ldir		;4d35
	ld hl,060dah		;4d37   ; caracteres 0x00-0x1F
	ld de,0e000h		;4d3a   ; en 0xE000
	ld bc,00100h		;4d3d   ; 0x100 bytes
	ldir		;4d40
	ld hl,0619ah		;4d42   ; 0x20-0x7F: el mismo juego tres veces, cada uno con otro color
	ld b,001h		;4d45   ; B = 1: 0x100 bytes, los caracteres 0x20-0x3F
	ldir		;4d47
	ld hl,0619ah		;4d49   ; otra vez: 0x40-0x5F
	ld b,001h		;4d4c
	ldir		;4d4e   ; LDIR
	ld hl,0619ah		;4d50   ; y 0x60-0x7F; 0x80-0xFF quedan a cero
	ld b,001h		;4d53
	ldir		;4d55
	ld hl,0e000h		;4d57   ; los 256 patrones a la pagina 0x0800...
	ld de,00800h		;4d5a   ; pagina 0x0800
	ld bc,00800h		;4d5d   ; 2 KB
	call 0005ch		;4d60   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e000h		;4d63   ; ...y a la 0x1800
	ld de,01800h		;4d66   ; pagina 0x1800
	ld bc,00800h		;4d69
	call 0005ch		;4d6c   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,05cfah		;4d6f   ; los sprites: 0x60 bytes de 0x5CFA, ampliados por 0x4DCF
	ld de,0e000h		;4d72   ; ...en 0xE000
	ld bc,00060h		;4d75   ; 0x60 bytes
	ldir		;4d78
	ld hl,0e060h		;4d7a   ; girados, desde 0xE060
	ld de,0e000h		;4d7d   ; desde los 3 primeros
	call gira_sprites		;4d80   ; los otros 9
	ld hl,0e000h		;4d83   ; los 12 dibujos del coche
	ld de,03000h		;4d86   ; en 0x3000
	ld bc,00180h		;4d89   ; 12 dibujos
	call 0005ch		;4d8c   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,05d5ah		;4d8f   ; los dibujos 0x30-0x4F
	ld de,03180h		;4d92   ; en 0x3180
	ld bc,00100h		;4d95   ; 0x100 bytes
	call 0005ch		;4d98   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,05e1ah		;4d9b   ; los dibujos 0x80-0xD7, y vuelve
	ld de,03400h		;4d9e   ; en 0x3400
	ld bc,002c0h		;4da1   ; 0x2C0 bytes
	jp 0005ch		;4da4   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM, y vuelve

; ----------------------------------------------------------------------
; DATOS registros_vdp: R0-R7: 00 82 01 1E 01 0E 06 F0
;   0x4da7..0x4daf  (8 bytes)
DATA_registros_vdp:
	defb 000h,082h,001h,01eh,001h,00eh,006h,0f0h	; 4da7  ........

; ----------------------------------------------------------------------
; DATOS colores: La tabla de colores (0x0780): un byte por cada 8 caracteres
;   0x4daf..0x4dcf  (32 bytes)
DATA_colores:
	defb 0f0h,0f0h,080h,0f0h,070h,070h,070h,070h,0f0h,0f0h,0f0h,0f0h,080h,080h,080h,080h	; 4daf  ....pppp........
	defb 029h,092h,0f0h,0f0h,0a0h,0a0h,0f0h,0f0h,010h,010h,060h,060h,0f0h,0f0h,0f0h,0f0h	; 4dbf  ).........``....

; ======================================================================
; CODIGO 0x4dcf..0x4ed2  (259 bytes)
; ======================================================================


gira_sprites:		; Nueve veces: el sprite de 16x16 en DE, girado un cuarto de vuelta, en HL (cada cuarto de 8x8 traspuesto por 0x4DFA, en otro sitio)
	ld b,009h		;4dcf   ; 9 dibujos nuevos
L_4DD1:
	push bc			;4dd1
	push hl			;4dd2
	ld bc,00010h		;4dd3   ; el cuarto de arriba a la izquierda (bytes 0-7)...
	add hl,bc			;4dd6
	call traspone		;4dd7   ; ...traspuesto, arriba a la derecha (+0x10)
	pop hl			;4dda
	push hl			;4ddb
	call traspone		;4ddc   ; el de abajo a la izquierda, arriba a la izquierda
	pop hl			;4ddf
	push hl			;4de0
	ld bc,00018h		;4de1   ; el de arriba a la derecha, abajo a la derecha (+0x18)
	add hl,bc			;4de4
	call traspone		;4de5
	pop hl			;4de8
	push hl			;4de9
	ld bc,00008h		;4dea   ; el de abajo a la derecha, abajo a la izquierda (+8)
	add hl,bc			;4ded
	call traspone		;4dee
	pop hl			;4df1
	ld bc,00020h		;4df2   ; el dibujo siguiente
	add hl,bc			;4df5
	pop bc			;4df6
	djnz L_4DD1		;4df7
	ret			;4df9
traspone:		; 8 bytes de DE, traspuestos en los 8 de HL: cada bit de la fila pasa a una columna
	ld c,008h		;4dfa   ; 8 filas
L_4DFC:
	ld a,(de)			;4dfc
	inc de			;4dfd
	push hl			;4dfe
	ld b,008h		;4dff   ; 8 bits
L_4E01:
	add a,a			;4e01   ; el bit de la izquierda...
	rr (hl)		;4e02   ; ...entra en el byte de su columna
	inc hl			;4e04
	djnz L_4E01		;4e05
	pop hl			;4e07
	dec c			;4e08
	jr nz,L_4DFC		;4e09
	ret			;4e0b
desliza:		; El desplazamiento fino: los patrones 0x80-0x8F de la pagina oculta (0x0C00 o 0x1C00) desde la tabla 0x4ED2 segun el paso fino X, corridos segun el Y; si el coche cambio de casilla, la ventana 0xEF00 a la pagina oculta (23 x 24) y cambio de pagina
	ld a,(0e089h)		;4e0c   ; el paso fino X (-12 a +11, un pixel cada uno) + 0x18, & 7: el pixel dentro del caracter
	add a,018h		;4e0f
	and 007h		;4e11
	add a,a			;4e13
	ld hl,04ed2h		;4e14   ; su puntero en 0x4ED2
	add a,l			;4e17
	ld l,a			;4e18
	ld a,000h		;4e19
	adc a,h			;4e1b
	ld h,a			;4e1c
	ld a,(hl)			;4e1d
	inc hl			;4e1e
	ld h,(hl)			;4e1f
	ld l,a			;4e20
	ld a,(0e08bh)		;4e21   ; el paso fino Y, al reves
	add a,018h		;4e24
	neg		;4e26
	and 007h		;4e28
	inc a			;4e2a
	ld b,a			;4e2b   ; el comienzo, 1 a 8 bytes antes
L_4E2C:
	dec hl			;4e2c
	djnz L_4E2C		;4e2d
	ld a,(0e087h)		;4e2f   ; la pagina oculta: la que no se ve en este paso
	rra			;4e32
	jr nc,L_4E41		;4e33
	ld de,00c00h		;4e35   ; los 16 patrones a 0x0C00...
	ld bc,00080h		;4e38
	call 0005ch		;4e3b   ; BIOS LDIRVM - Block transfers to VRAM from memory
	jp L_4E4D		;4e3e
L_4E41:
	ld de,01c00h		;4e41   ; ...o a 0x1C00
	ld bc,00080h		;4e44
	call 0005ch		;4e47   ; BIOS LDIRVM - Block transfers to VRAM from memory
	jp L_4E4D		;4e4a
L_4E4D:
	ld de,0e08bh		;4e4d   ; la columna fina de ahora...
	ld hl,0e08ch		;4e50
	ld a,(de)			;4e53
	add a,01fh		;4e54   ; ...+ 0x1F...
	rra			;4e56   ; ...entre 8: la columna fina (0-7)
	rra			;4e57
	rra			;4e58
	and 007h		;4e59
	cp (hl)			;4e5b   ; ...contra la de antes (0xE08C)
	jr nz,L_4E7F		;4e5c
	ld b,a			;4e5e   ; igual: mira la fila
	dec de			;4e5f   ; DE: el paso fino Y
	dec de			;4e60
	inc hl			;4e61   ; 0xE08D: la fila fina
	ld a,(de)			;4e62   ; el paso fino Y...
	add a,018h		;4e63   ; ...+ 0x18...
	rra			;4e65   ; ...entre 8
	rra			;4e66
	rra			;4e67
	and 007h		;4e68
	cp (hl)			;4e6a   ; igual tambien: nada que volcar
	jp z,radar		;4e6b   ; misma casilla: solo los patrones, y el radar (0x52EA)
	ld (hl),a			;4e6e   ; la fila nueva
	ld hl,0ef00h		;4e6f   ; en la ventana: 0xEF00 + columna...
	add a,l			;4e72
	ld l,a			;4e73
	ld a,000h		;4e74
	adc a,h			;4e76
	ld h,a			;4e77
	ld de,0001eh		;4e78   ; ...+ 30 por fila
	inc b			;4e7b
	jp L_4E9A		;4e7c   ; una fila de menos, que el bucle resta
L_4E7F:
	ld (hl),a			;4e7f   ; la columna nueva
	ld b,a			;4e80
	dec de			;4e81   ; DE: el paso fino Y
	dec de			;4e82
	inc hl			;4e83
	ld a,(de)			;4e84   ; la Y fina...
	add a,018h		;4e85
	rra			;4e87
	rra			;4e88
	rra			;4e89
	and 007h		;4e8a
	ld (hl),a			;4e8c   ; y la fila
	ld hl,0ef00h		;4e8d
	add a,l			;4e90   ; + columna
	ld l,a			;4e91
	ld a,000h		;4e92
	adc a,h			;4e94
	ld h,a			;4e95
	ld de,0001eh		;4e96   ; 30 por fila
	inc b			;4e99   ; una fila de menos, que el bucle resta
L_4E9A:
	dec b			;4e9a   ; HL = 0xEF00 + columna + 30 * fila
	jr z,vuelca_ventana		;4e9b   ; la fila: lista
	add hl,de			;4e9d   ; + 30
	jr L_4E9A		;4e9e
vuelca_ventana:		; 24 filas de 23 caracteres de la ventana (filas de 30) a la pagina oculta, y esa pasa a ser la que se ve
	ld b,018h		;4ea0   ; 24 filas
	ld de,00400h		;4ea2
	ld a,(0e08eh)		;4ea5   ; la que se ve es la 0x1400...
	and a			;4ea8
	jp nz,L_4EB7		;4ea9
	ld a,001h		;4eac   ; ...la 0x0400: se escribe en la 0x1400 y pasa a verse
	ld (0e08eh),a		;4eae
	ld de,01400h		;4eb1
	jp L_4EBB		;4eb4
L_4EB7:
	xor a			;4eb7   ; se escribe en la 0x0400
	ld (0e08eh),a		;4eb8
L_4EBB:
	push bc			;4ebb
	push hl			;4ebc
	push de			;4ebd
	ld bc,00017h		;4ebe   ; 23 caracteres
	call 0005ch		;4ec1   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;4ec4
	ld bc,00020h		;4ec5   ; la fila siguiente de la pagina: +32
	add hl,bc			;4ec8
	ex de,hl			;4ec9   ; DE: la fila siguiente de la VRAM
	pop hl			;4eca
	ld c,01eh		;4ecb   ; la de la ventana: +30
	add hl,bc			;4ecd   ; + 30
	pop bc			;4ece
	djnz L_4EBB		;4ecf
	ret			;4ed1

; ----------------------------------------------------------------------
; DATOS desliza_tabla: Ocho punteros: los 16 patrones de la carretera para
;   cada paso fino en X (0x80 bytes cada uno, desde 0x4EEB)
;   0x4ed2..0x4ee2  (16 bytes)
DATA_desliza_tabla:
	defb 0ebh,04eh,06bh,04fh,0ebh,04fh,06bh,050h,0ebh,050h,06bh,051h,0ebh,051h,06bh,052h	; 4ed2  .NkO.OkP.PkQ.QkR

; ----------------------------------------------------------------------
; DATOS patrones_carretera: Los 16 patrones de la carretera (0x80-0x8F) en sus
;   8 pasos finos en X, 0x80 bytes cada uno desde 0x4EEB; los 9 ceros de
;   delante se leen al correr el comienzo hacia atras por el paso en Y
;   0x4ee2..0x52ea  (1032 bytes)
DATA_patrones_carretera:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4ee2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4ef2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4f02  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4f12  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4f22  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 4f32  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4f42  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4f52  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,001h,001h	; 4f62  ................
	defb 001h,001h,001h,001h,001h,001h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h	; 4f72  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4f82  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 4f92  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,001h,001h,001h,001h,001h,001h	; 4fa2  ................
	defb 001h,001h,001h,001h,001h,001h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h	; 4fb2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 4fc2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 4fd2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,003h,003h,003h,003h,003h,003h,003h,003h	; 4fe2  ................
	defb 003h,003h,003h,003h,003h,003h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h	; 4ff2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5002  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 5012  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,003h,003h,003h,003h,003h,003h,003h,003h	; 5022  ................
	defb 003h,003h,003h,003h,003h,003h,003h,003h,000h,000h,000h,000h,000h,000h,000h,000h	; 5032  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5042  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0fch,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 5052  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,007h,007h,007h,007h,007h,007h,007h,007h	; 5062  ................
	defb 007h,007h,007h,007h,007h,007h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h	; 5072  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5082  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 5092  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,007h,007h,007h,007h,007h,007h,007h,007h	; 50a2  ................
	defb 007h,007h,007h,007h,007h,007h,007h,007h,000h,000h,000h,000h,000h,000h,000h,000h	; 50b2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 50c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h,0f8h	; 50d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 50e2  ................
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh,000h,000h,000h,000h,000h,000h,000h,000h	; 50f2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5102  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 5112  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 5122  ................
	defb 00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh,000h,000h,000h,000h,000h,000h,000h,000h	; 5132  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5142  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h,0f0h	; 5152  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 5162  ................
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh,000h,000h,000h,000h,000h,000h,000h,000h	; 5172  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5182  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 5192  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh	; 51a2  ................
	defb 01fh,01fh,01fh,01fh,01fh,01fh,01fh,01fh,000h,000h,000h,000h,000h,000h,000h,000h	; 51b2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 51c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h,0e0h	; 51d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 51e2  ........????????
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,000h,000h,000h,000h,000h,000h,000h,000h	; 51f2  ????????........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5202  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 5212  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh	; 5222  ........????????
	defb 03fh,03fh,03fh,03fh,03fh,03fh,03fh,03fh,000h,000h,000h,000h,000h,000h,000h,000h	; 5232  ????????........
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5242  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h,0c0h	; 5252  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; 5262  ................
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh,000h,000h,000h,000h,000h,000h,000h,000h	; 5272  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 5282  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,080h,080h,080h,080h,080h,080h,080h	; 5292  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh	; 52a2  ................
	defb 07fh,07fh,07fh,07fh,07fh,07fh,07fh,07fh,000h,000h,000h,000h,000h,000h,000h,000h	; 52b2  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 52c2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,080h,080h,080h,080h,080h,080h,080h,080h	; 52d2  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h	; 52e2  ........

; ======================================================================
; CODIGO 0x52ea..0x5cfa  (2576 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL RADAR Y LAS BANDERAS =====
; ----------------------------------------------------------------------
radar:		; El radar: la capa de banderas 0xEE00 copiada en 0xEE80; la ultima bandera (0xE0A5) parpadea cada 8 pasos; los 7 coches de 0xE300 encima, el jugador (0xB0 o 0xC0, cambia cada 16 pasos) y las 14 filas de 8 caracteres a la pagina que se ve (columna 23, fila 7)
	ld hl,0ee00h		;52ea   ; la capa de banderas a la del dibujo
	ld de,0ee80h		;52ed
	ld bc,00070h		;52f0
	ldir		;52f3
	ld a,(0e087h)		;52f5   ; la bandera de 0xE0A5 se apaga 8 pasos de cada 16
	and 008h		;52f8
	jr z,L_5301		;52fa
	ld hl,(0e0a5h)		;52fc
	ld (hl),090h		;52ff   ; apagada
L_5301:
	ld ix,0e300h		;5301   ; los coches, en dos turnos: si caen en una casilla ocupada, unos se ven en los pasos pares y otros en los impares
	call punto_coche_par		;5305
	call punto_coche_impar		;5308
	call punto_coche_impar		;530b
	call punto_coche_par		;530e
	call punto_coche_par		;5311
	call punto_coche_impar		;5314
	call punto_coche_par		;5317
	ld a,(0e0a3h)		;531a   ; el jugador
	ld d,a			;531d
	ld a,(0e0a4h)		;531e
	ld e,a			;5321
	ld c,0b0h		;5322   ; 0xB0...
	ld a,(0e087h)		;5324
	and 010h		;5327
	jr z,L_532D		;5329
	ld c,0c0h		;532b   ; ...o 0xC0, cada 16 pasos
L_532D:
	call punto_radar		;532d
	ld hl,0ee80h		;5330   ; 14 filas de 8
	ld b,00eh		;5333
	ld de,004f7h		;5335   ; columna 23, fila 7
	ld a,(0e08eh)		;5338   ; en la pagina que se ve
	and a			;533b
	jr z,L_5341		;533c
	ld de,014f7h		;533e
L_5341:
	push bc			;5341
	push de			;5342
	push hl			;5343
	ld bc,00008h		;5344
	call 0005ch		;5347   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM una fila
	pop hl			;534a
	ld bc,00008h		;534b   ; la fila siguiente de la capa
	add hl,bc			;534e
	pop de			;534f
	ex de,hl			;5350
	ld bc,00020h		;5351   ; y de la pagina
	add hl,bc			;5354
	ex de,hl			;5355
	pop bc			;5356
	djnz L_5341		;5357
	ret			;5359
punto_coche_par:		; Un coche de 0xE300 (IX, 0x10 bytes) en el radar, con el caracter 0xD0 + su cuarto de casilla; sobre algo ya pintado, solo en los pasos pares
	ld a,(ix+000h)		;535a
	and a			;535d   ; vacio: nada
	ret z			;535e
	ld d,(ix+005h)		;535f   ; columna
	ld e,(ix+008h)		;5362   ; fila
	ld bc,00010h		;5365   ; el siguiente
	add ix,bc		;5368   ; IX: el siguiente
	ld c,0d0h		;536a   ; los coches: 0xD0
punto_radar:		; El punto (D columna, E fila del laberinto) en la capa 0xEE80: caracter C + (D & 3) + 4 * (E & 3), en la casilla (D >> 2, E >> 1 ... de 8 por fila)
	ld a,d			;536c   ; C + columna & 3...
	and 003h		;536d   ; el cuarto de la columna
	or c			;536f   ; + C
	ld c,a			;5370
	ld a,e			;5371   ; ...+ 4 * (fila & 3)
	add a,a			;5372   ; el de la fila, * 4
	add a,a			;5373
	and 00ch		;5374   ; & 0x0C
	or c			;5376   ; + C
	ld c,a			;5377
	ld a,d			;5378   ; la casilla de la capa: columna / 4...
	rra			;5379   ; la columna / 4 (8 columnas)
	rra			;537a
	and 007h		;537b
	ld l,a			;537d   ; L
	ld a,e			;537e   ; ...+ 8 * (fila / 4)
	add a,a			;537f   ; la fila / 4, * 8
	and 078h		;5380   ; & 0x78
	or l			;5382   ; + columna / 4
	ld l,a			;5383
	ld h,000h		;5384   ; 0xEE80 + casilla
	ld de,0ee80h		;5386
	add hl,de			;5389
	ld a,(hl)			;538a   ; ya hay algo
	cp 090h		;538b   ; 0x90: vacio, se pinta
	jr z,L_5394		;538d
	ld a,(0e087h)		;538f   ; encima, solo en los pasos pares
	rra			;5392   ; pasos impares: no
	ret c			;5393
L_5394:
	ld (hl),c			;5394   ; pintado
	ret			;5395   ; y vuelve
punto_coche_impar:		; Como 0x535A, pero sobre algo ya pintado solo en los pasos impares
	ld a,(ix+000h)		;5396   ; vacio: nada
	and a			;5399   ; nada
	ret z			;539a
	ld d,(ix+005h)		;539b   ; columna
	ld e,(ix+008h)		;539e   ; fila
	ld bc,00010h		;53a1   ; el siguiente
	add ix,bc		;53a4   ; IX: el siguiente
	ld c,0d0h		;53a6   ; los coches: 0xD0
	ld a,d			;53a8   ; el cuarto de la columna
	and 003h		;53a9
	or c			;53ab   ; + columna & 3
	ld c,a			;53ac
	ld a,e			;53ad   ; + 4 * el de la fila
	add a,a			;53ae
	add a,a			;53af
	and 00ch		;53b0   ; & 0x0C
	or c			;53b2   ; + 0xD0
	ld c,a			;53b3   ; C: el caracter
	ld a,d			;53b4   ; la columna / 4
	rra			;53b5
	rra			;53b6
	and 007h		;53b7
	ld l,a			;53b9   ; L
	ld a,e			;53ba   ; + 8 * (fila / 4)
	add a,a			;53bb   ; fila * 2...
	and 078h		;53bc   ; ...& 0x78: (fila / 4) * 8
	or l			;53be   ; + columna / 4
	ld l,a			;53bf
	ld h,000h		;53c0   ; 0xEE80 + casilla
	ld de,0ee80h		;53c2   ; la capa de dibujo
	add hl,de			;53c5
	ld a,(hl)			;53c6   ; ya hay algo
	cp 090h		;53c7   ; 0x90: vacio, se pinta
	jr z,L_53D0		;53c9
	ld a,(0e087h)		;53cb   ; encima, solo en los impares
	rra			;53ce   ; pasos pares: no
	ret nc			;53cf
L_53D0:
	ld (hl),c			;53d0   ; pintado
	ret			;53d1
pon_banderas:		; Diez banderas (0xE100, 0x10 bytes cada una) en casillas al azar: sin pared, lejos de las rocas 0xE200 y de las otras banderas (menos de 3 en X y en Y), y fuera de la salida (columnas 10-20 de las filas 0-3 y 50-55); cada una a la capa del radar 0xEE00 (0xA0 + cuarto de casilla); 0xE0A5 queda en la ultima
	ld hl,0ee00h		;53d2   ; la capa de banderas en blanco (0x90)
	ld de,0ee01h		;53d5
	ld bc,0006fh		;53d8
	ld (hl),090h		;53db   ; el blanco del radar
	ldir		;53dd
	ld hl,0e100h		;53df   ; las banderas
	ld a,00ah		;53e2   ; 10 banderas por coger
	ld (0e0aeh),a		;53e4   ; por coger
	ld b,a			;53e7
L_53E8:
	ld (hl),001h		;53e8   ; viva
	inc hl			;53ea
	push hl			;53eb   ; HL
L_53EC:
	call azar		;53ec   ; columna al azar, 0-31
	and 01fh		;53ef
	ld h,a			;53f1
L_53F2:
	call azar		;53f2   ; fila al azar, 0-55
	and 03fh		;53f5
	cp 038h		;53f7   ; 56 o mas: otra
	jr nc,L_53F2		;53f9
	ld l,a			;53fb
	cp 004h		;53fc   ; filas 0-3...
	jr c,L_5404		;53fe
	cp 032h		;5400   ; ...y 50-55...
	jr c,L_540D		;5402
L_5404:
	ld a,h			;5404   ; las filas del principio y del final solo fuera de las columnas 10-20
	cp 00ah		;5405
	jr c,L_540D		;5407
	cp 015h		;5409   ; columnas 10-20: otra
	jr c,L_53EC		;540b
L_540D:
	call es_pared		;540d   ; en una pared: otra
	jr c,L_53EC		;5410
	ex de,hl			;5412   ; DE: columna y fila
	ld hl,0e200h		;5413   ; las rocas
	ld a,(0e09ch)		;5416
	and a			;5419   ; ninguna roca
	jr z,L_5436		;541a   ; cuantas
	ld c,a			;541c
L_541D:
	inc hl			;541d   ; la columna de la roca...
	ld a,(hl)			;541e
	inc hl			;541f
	sub d			;5420   ; la diferencia + 3: menos de 7 es "a menos de 4"
	add a,003h		;5421   ; ...a menos de 4: mira la fila
	cp 007h		;5423
	jr nc,L_542F		;5425
	ld a,(hl)			;5427   ; la fila
	sub e			;5428   ; la diferencia en filas
	add a,003h		;5429
	cp 007h		;542b
	jr c,L_53EC		;542d   ; tambien: otra casilla
L_542F:
	ld a,l			;542f   ; la roca siguiente
	add a,00eh		;5430
	ld l,a			;5432
	dec c			;5433
	jr nz,L_541D		;5434
L_5436:
	ld hl,0e100h		;5436   ; las banderas ya puestas
	ld a,00ah		;5439   ; las ya puestas: 10 - las que faltan
	sub b			;543b
	jr z,L_5458		;543c
	ld c,a			;543e
L_543F:
	inc hl			;543f   ; la columna...
	ld a,(hl)			;5440
	inc hl			;5441
	sub d			;5442   ; ...a menos de 4
	add a,003h		;5443
	cp 007h		;5445
	jr nc,L_5451		;5447
	ld a,(hl)			;5449   ; la fila
	sub e			;544a   ; ...a menos de 4: otra
	add a,003h		;544b
	cp 007h		;544d
	jr c,L_53EC		;544f
L_5451:
	ld a,l			;5451   ; la siguiente
	add a,00eh		;5452
	ld l,a			;5454
	dec c			;5455
	jr nz,L_543F		;5456
L_5458:
	pop hl			;5458   ; la casilla de la bandera
	ld (hl),d			;5459   ; columna...
	inc hl			;545a
	ld (hl),e			;545b   ; ...y fila de la bandera
	inc hl			;545c   ; HL: el siguiente campo
	push hl			;545d
	ld a,d			;545e   ; el caracter del radar: 0xA0 + cuarto de casilla
	and 003h		;545f   ; columna & 3
	ld c,a			;5461
	ld a,e			;5462   ; fila...
	add a,a			;5463   ; ...* 4
	add a,a			;5464
	or c			;5465   ; + columna & 3
	and 00fh		;5466   ; 0-15
	or 0a0h		;5468   ; + 0xA0
	ld c,a			;546a
	ld hl,0ee00h		;546b   ; en la capa
	ld a,d			;546e   ; columna...
	rra			;546f   ; ...entre 4...
	rra			;5470
	and 007h		;5471
	add a,l			;5473   ; ...+ 0xEE00
	ld l,a			;5474
	ld a,e			;5475   ; fila...
	add a,a			;5476   ; ...* 2 (de 4 en 4, * 8)
	and 078h		;5477
	add a,l			;5479   ; +
	ld l,a			;547a
	ld (hl),c			;547b
	set 7,l		;547c   ; 0xE0A5: su sitio en la capa de dibujo
	ld (0e0a5h),hl		;547e
	pop hl			;5481   ; HL de la bandera
	ld a,l			;5482   ; la bandera siguiente
	and 0f0h		;5483
	add a,010h		;5485   ; al bloque siguiente
	ld l,a			;5487
	dec b			;5488   ; una menos
	jp nz,L_53E8		;5489
	ret			;548c
banderas_a_pantalla:		; Las coordenadas de pantalla de las banderas: X = (columna - 15) * 24 + 0x58, Y = (fila - 50) * 24 + 0x6F; el dibujo: la ultima 0x38 color 8, la penultima 0x34 color 8, las demas 0x30 color 2
	ld hl,0e100h		;548d
	ld b,00ah		;5490
L_5492:
	ld a,(hl)			;5492   ; cogida: no
	and a			;5493
	jp z,L_54E6		;5494
	inc hl			;5497
	ld d,(hl)			;5498
	inc hl			;5499
	ld e,(hl)			;549a
	inc hl			;549b
	push hl			;549c
	ld h,000h		;549d   ; X = (columna - 15) * 24...
	ld a,d			;549f
	sub 00fh		;54a0   ; la columna - 15
	jp p,L_54A6		;54a2
	dec h			;54a5
L_54A6:
	ld c,a			;54a6
	add a,a			;54a7   ; * 3
	add a,c			;54a8
	ld l,a			;54a9
	add hl,hl			;54aa   ; * 8: * 24
	add hl,hl			;54ab
	add hl,hl			;54ac
	ld a,e			;54ad   ; ...+ 0x58
	ld de,00058h		;54ae   ; + 0x58
	add hl,de			;54b1
	ex de,hl			;54b2
	pop hl			;54b3
	ld (hl),e			;54b4   ; X baja...
	inc hl			;54b5
	ld (hl),d			;54b6   ; ...y alta
	inc hl			;54b7
	push hl			;54b8
	ld h,000h		;54b9   ; Y = (fila - 50) * 24...
	sub 032h		;54bb   ; la fila - 50
	jp p,L_54C1		;54bd
	dec h			;54c0
L_54C1:
	ld l,a			;54c1
	add a,a			;54c2   ; * 3
	add a,l			;54c3
	ld l,a			;54c4
	add hl,hl			;54c5   ; * 8
	add hl,hl			;54c6
	add hl,hl			;54c7
	ld de,0006fh		;54c8   ; ...+ 0x6F
	add hl,de			;54cb   ; + 0x6F
	ex de,hl			;54cc
	pop hl			;54cd
	ld (hl),e			;54ce   ; Y baja...
	inc hl			;54cf
	ld (hl),d			;54d0   ; ...y alta
	inc hl			;54d1
	ld a,038h		;54d2   ; la ultima: la S
	ld e,008h		;54d4
	ld c,b			;54d6
	dec c			;54d7   ; B = 1: la ultima en ponerse
	jr z,L_54E3		;54d8
	ld a,034h		;54da   ; la penultima: la L
	dec c			;54dc
	jr z,L_54E3		;54dd   ; B = 2: la penultima
	ld a,030h		;54df   ; las demas
	ld e,002h		;54e1   ; color 2
L_54E3:
	ld (hl),a			;54e3   ; dibujo y color
	inc hl			;54e4
	ld (hl),e			;54e5
L_54E6:
	ld a,l			;54e6   ; la siguiente
	and 0f0h		;54e7
	add a,010h		;54e9
	ld l,a			;54eb
	djnz L_5492		;54ec
	ret			;54ee
azar:		; Numero al azar en A: 0xE098 = 0xE098 * 5 + 1, mas un registro de desplazamiento de 16 bits en 0xE099 (si esta a 0 arranca en 0x55AA)
	ld a,(0e098h)		;54ef   ; x * 5 + 1
	ld c,a			;54f2
	add a,a			;54f3
	add a,a			;54f4
	add a,c			;54f5
	inc a			;54f6
	ld (0e098h),a		;54f7
	ld c,a			;54fa
	push hl			;54fb
	ld hl,(0e099h)		;54fc   ; el registro de 16 bits
	ld a,h			;54ff
	or l			;5500
	jr nz,L_5506		;5501
	ld hl,l55aah		;5503   ; a 0, la semilla
L_5506:
	ld a,h			;5506   ; el bit de entrada: los bits altos de H xor L...
	xor l			;5507
	add a,a			;5508
	add a,a			;5509
	adc hl,hl		;550a   ; ...entran por la derecha
	ld (0e099h),hl		;550c
	ld a,l			;550f
	pop hl			;5510
	add a,c			;5511   ; mas el contador
	ret			;5512
banderas:		; Cada paso, las banderas vivas (0xE100) se corren con el mapa (0xE096 en X, 0xE097 en Y); las que caen en la ventana van a la lista de sprites, y si tocan el coche (a menos de 0x19 del centro) se cogen (0x5596); la que se sale de la ventana y estaba en 2 (puntuacion a la vista) se borra
	ld hl,0e100h		;5513
	ld b,00ah		;5516   ; 10 banderas
L_5518:
	ld a,(hl)			;5518   ; cogida: la siguiente
	and a			;5519
	jp z,L_5580		;551a
	inc hl			;551d   ; la X, mas lo que se corrio el mapa
	inc hl			;551e
	inc hl			;551f
	ld e,(hl)			;5520
	inc hl			;5521
	ld d,(hl)			;5522
	push hl			;5523
	ld a,(0e096h)		;5524   ; lo que se corrio en X, con signo
	ld l,a			;5527
	ld h,000h		;5528
	rla			;552a
	jr nc,L_552E		;552b
	dec h			;552d
L_552E:
	add hl,de			;552e   ; + la X de la bandera
	ex de,hl			;552f   ; DE: la X nueva
	pop hl			;5530   ; HL
	ld (hl),d			;5531   ; guardada
	dec hl			;5532
	ld (hl),e			;5533
	inc hl			;5534   ; al campo Y
	inc hl			;5535
	push bc			;5536   ; BC del bucle
	ld c,(hl)			;5537   ; la Y, mas lo que se corrio
	inc hl			;5538
	ld b,(hl)			;5539   ; ...alta
	push hl			;553a
	ld a,(0e097h)		;553b   ; lo que se corrio en Y, con signo
	ld l,a			;553e
	ld h,000h		;553f
	rla			;5541
	jr nc,L_5545		;5542
	dec h			;5544
L_5545:
	add hl,bc			;5545   ; + la Y
	ld b,h			;5546
	ld c,l			;5547
	pop hl			;5548
	ld (hl),b			;5549   ; guardada
	dec hl			;554a
	ld (hl),c			;554b
	ld a,b			;554c   ; fuera de la ventana: X >= 0xA9 o Y >= 0xE0, o parte alta no nula
	or d			;554d
	jr nz,L_5589		;554e   ; parte alta de X o Y: fuera
	ld a,e			;5550   ; X de 0xA9 o mas: el sprite pisaria el marcador (la ventana mide 23 caracteres, 184 pixeles)
	cp 0a9h		;5551
	jr nc,L_5589		;5553
	ld a,c			;5555
	cp 0e0h		;5556   ; Y de 0xE0 o mas: fuera
	jr nc,L_5589		;5558
	sub 018h		;555a   ; la Y del sprite: 0x18 menos
	inc hl			;555c
	inc hl			;555d   ; dibujo
	ld d,(hl)			;555e
	inc hl			;555f
	ld c,(hl)			;5560   ; color
	push hl			;5561
	ld hl,(0e094h)		;5562   ; a la lista de sprites
	ld (hl),a			;5565   ; Y
	inc hl			;5566
	ld (hl),e			;5567   ; X
	inc hl			;5568
	ld (hl),d			;5569   ; dibujo
	inc hl			;556a
	ld (hl),c			;556b   ; color
	inc hl			;556c
	ld (0e094h),hl		;556d   ; fin de la lista
	pop hl			;5570
	sub 04bh		;5571   ; el coche esta en Y 0x57, X 0x58 (desde 0x4B/0x4C, 0x19 de ancho)
	cp 019h		;5573
	jr nc,L_557F		;5575
	ld a,e			;5577   ; la X
	sub 04ch		;5578
	cp 019h		;557a
	jp c,coge_bandera		;557c   ; tocando al coche: cogida
L_557F:
	pop bc			;557f   ; BC del bucle
L_5580:
	ld a,l			;5580   ; la siguiente
	and 0f0h		;5581
L_5583:
	add a,010h		;5583   ; la siguiente: 16 bytes mas
	ld l,a			;5585
	djnz L_5518		;5586
	ret			;5588
L_5589:
	pop bc			;5589
	ld a,l			;558a   ; el principio de la bandera
	and 0f0h		;558b
	ld l,a			;558d
	ld c,(hl)			;558e   ; el estado
	dec c			;558f   ; estaba en 1 (viva): se queda
	jr z,L_5583		;5590
	ld (hl),000h		;5592   ; la puntuacion se borra
	jr L_5583		;5594
coge_bandera:		; Una bandera cogida: suena (0xE540); la 0x34 activa 0xE0BB (la de la gasolina), la 0x38 activa 0xE0AD (dobla) y suena otra cosa (0xE541); el dibujo pasa a ser su puntuacion (0x78 + 8 por cada una cogida, +4 si se dobla), se suma (0x67E6) y se borra del radar; con la ultima, 0xE0AF = ronda acabada
	ld a,001h		;5596   ; la puntuacion a la vista
	ld (hl),a			;5598   ; estado 1, dibujo...
	dec hl			;5599   ; HL: el dibujo
	push hl			;559a
	ld a,l			;559b   ; el estado
	and 0f0h		;559c
	ld l,a			;559e
	ld a,(hl)			;559f   ; el estado...
	pop hl			;55a0
	dec a			;55a1   ; ...si ya era la puntuacion, nada mas
	jp nz,L_557F		;55a2
	inc a			;55a5   ; el sonido de la bandera
	ld (0e540h),a		;55a6
	ld a,d			;55a9   ; el dibujo
L_55AA:
	cp 034h		;55aa   ; la L
	jr nz,L_55B5		;55ac
	ld a,001h		;55ae   ; la L: la cuenta de la gasolina
	ld (0e0bbh),a		;55b0
	jr L_55C6		;55b3   ; sin sonar como las demas
L_55B5:
	cp 038h		;55b5   ; la S
	jr nz,L_55C6		;55b7
	xor a			;55b9
	ld (0e540h),a		;55ba   ; sin el sonido normal...
	inc a			;55bd   ; ...con el de la S
	ld (0e541h),a		;55be
	ld a,001h		;55c1   ; dobla desde ahora
	ld (0e0adh),a		;55c3
L_55C6:
	ld a,(0e0ach)		;55c6   ; 0xE0AC: cuantas lleva; el valor de la siguiente
	inc a			;55c9   ; una cogida mas
	ld (0e0ach),a		;55ca
	add a,a			;55cd   ; el dibujo de la puntuacion: 0x80, 0x88...
	add a,a			;55ce
	add a,a			;55cf
	add a,078h		;55d0   ; ...+ 0x78
	ld c,a			;55d2
	ld a,(0e0adh)		;55d3
	and a			;55d6
	jr z,L_55DD		;55d7
	ld a,c			;55d9   ; doblada: +4
	add a,004h		;55da
	ld c,a			;55dc
L_55DD:
	ld (hl),c			;55dd   ; el dibujo de la bandera pasa a la puntuacion
	push hl			;55de
	ld hl,(0e094h)		;55df   ; y en el sprite que se acaba de poner: dibujo...
	dec hl			;55e2
	ld (hl),001h		;55e3   ; ...color 1
	dec hl			;55e5
	ld (hl),c			;55e6
	pop hl			;55e7
	ld a,l			;55e8   ; el principio del bloque
	and 0f0h		;55e9
	ld l,a			;55eb
	ld (hl),002h		;55ec   ; estado 2: puntuacion
	ld a,c			;55ee   ; los puntos: el dibujo / 4, a 0x67E6
	rra			;55ef
	rra			;55f0
	and 01fh		;55f1
	call suma_bandera		;55f3   ; suma
	push hl			;55f6   ; la bandera
	inc hl			;55f7   ; su casilla en el radar...
	ld d,(hl)			;55f8   ; columna
	inc hl			;55f9
	ld e,(hl)			;55fa   ; fila
	ld hl,0ee00h		;55fb   ; su casilla en la capa: columna / 4 ...
	ld a,d			;55fe
	rra			;55ff
	rra			;5600
	and 007h		;5601
	add a,l			;5603
	ld l,a			;5604
	ld a,e			;5605   ; ...+ 8 * (fila / 4)
	add a,a			;5606
	and 078h		;5607
	add a,l			;5609   ; + 8 * (fila / 4)
	ld l,a			;560a
	ld (hl),090h		;560b   ; ...se borra
	pop hl			;560d
	ld a,(0e0aeh)		;560e   ; una menos por coger
	dec a			;5611   ; una menos
	ld (0e0aeh),a		;5612   ; guardada
	jp nz,L_561D		;5615   ; quedan mas
	ld a,001h		;5618   ; era la ultima
	ld (0e0afh),a		;561a   ; ronda acabada
L_561D:
	call velocidades		;561d   ; las velocidades suben
	jp L_557F		;5620   ; la siguiente
pon_rocas:		; Las rocas (0xE09C): cada una en una de las 16 casillas fijas del laberinto de la ronda (0x7C00 + 0xE0 + 2 * azar, columna y fila), sin repetir
	ld hl,0e200h		;5623
	ld a,(0e09ch)		;5626
	and a			;5629
	ret z			;562a
	ld b,a			;562b
L_562C:
	ld (hl),001h		;562c   ; viva
	inc hl			;562e
	push hl			;562f
L_5630:
	call azar		;5630   ; una de las 16 casillas: 0xE0 + 2 * (azar & 0x0F)...
	ld hl,07c00h		;5633   ; los laberintos
	add a,a			;5636   ; * 2
	or 0e0h		;5637   ; + 0xE0
	ld l,a			;5639
	ld a,(0e0b0h)		;563a   ; ...del laberinto de la ronda
	rra			;563d
	rra			;563e
	and 003h		;563f
	or h			;5641   ; 0x7C + laberinto
	ld h,a			;5642
	ld d,(hl)			;5643   ; columna y fila
	inc hl			;5644   ; la fila
	ld e,(hl)			;5645
	ld hl,0e200h		;5646   ; las ya puestas...
	ld a,00ch		;5649   ; las ya puestas: 12 - las que faltan
	sub b			;564b
	jr z,L_5660		;564c   ; ninguna
	ld c,a			;564e
L_564F:
	inc hl			;564f   ; la columna
	ld a,(hl)			;5650
	inc hl			;5651
	cp d			;5652   ; ...en la misma casilla: otra
	jr nz,L_5659		;5653
	ld a,(hl)			;5655   ; la fila
	cp e			;5656
	jr z,L_5630		;5657
L_5659:
	ld a,l			;5659   ; la siguiente
	add a,00eh		;565a
	ld l,a			;565c
	dec c			;565d
	jr nz,L_564F		;565e
L_5660:
	pop hl			;5660   ; puesta
	ld (hl),d			;5661
	inc hl			;5662
	ld (hl),e			;5663
	ld a,l			;5664   ; la siguiente
	and 0f0h		;5665
	add a,010h		;5667
	ld l,a			;5669
	djnz L_562C		;566a   ; una menos
	ret			;566c
rocas_a_pantalla:		; Las coordenadas de pantalla de las rocas como las de las banderas; dibujo 0x3C, color 6
	ld hl,0e200h		;566d
	ld a,(0e09ch)		;5670   ; las rocas
	and a			;5673
	ret z			;5674
	ld b,a			;5675   ; cuantas
L_5676:
	ld a,(hl)			;5676
	and a			;5677
	jp z,L_56BB		;5678   ; sin poner
	inc hl			;567b
	ld d,(hl)			;567c   ; columna
	inc hl			;567d
	ld e,(hl)			;567e   ; fila
	inc hl			;567f
	push hl			;5680
	ld h,000h		;5681   ; H a 0
	ld a,d			;5683
	sub 00fh		;5684   ; la columna - 15
	jp p,L_568A		;5686
	dec h			;5689   ; negativa
L_568A:
	ld c,a			;568a
	add a,a			;568b   ; * 3
	add a,c			;568c
	ld l,a			;568d
	add hl,hl			;568e   ; * 8
	add hl,hl			;568f
	add hl,hl			;5690
	ld a,e			;5691
	ld de,00058h		;5692   ; + 0x58
	add hl,de			;5695
	ex de,hl			;5696
	pop hl			;5697
	ld (hl),e			;5698   ; X baja
	inc hl			;5699
	ld (hl),d			;569a   ; y alta
	inc hl			;569b
	push hl			;569c
	ld h,000h		;569d
	sub 032h		;569f   ; la fila - 50
	jp p,L_56A5		;56a1
	dec h			;56a4   ; negativa
L_56A5:
	ld l,a			;56a5
	add a,a			;56a6   ; * 3
	add a,l			;56a7
	ld l,a			;56a8
	add hl,hl			;56a9   ; * 8
	add hl,hl			;56aa
	add hl,hl			;56ab
	ld de,0006fh		;56ac   ; + 0x6F
	add hl,de			;56af
	ex de,hl			;56b0
	pop hl			;56b1
	ld (hl),e			;56b2   ; Y baja
	inc hl			;56b3
	ld (hl),d			;56b4   ; y alta
	inc hl			;56b5
	ld (hl),03ch		;56b6   ; dibujo 0x3C, color 6
	inc hl			;56b8
	ld (hl),006h		;56b9   ; color
L_56BB:
	ld a,l			;56bb   ; la siguiente
	and 0f0h		;56bc
	add a,010h		;56be
	ld l,a			;56c0
	djnz L_5676		;56c1
	ret			;56c3
rocas:		; Las rocas se corren con el mapa, van a la lista de sprites si se ven, y si tocan el coche (a menos de 0x11) 0xE0C9 = choque
	ld hl,0e200h		;56c4
	ld a,(0e09ch)		;56c7   ; las rocas de la ronda
	and a			;56ca
	ret z			;56cb   ; ninguna
	ld b,a			;56cc   ; cuantas
L_56CD:
	inc hl			;56cd   ; la X, mas lo que se corrio el mapa
	inc hl			;56ce
	inc hl			;56cf
	ld e,(hl)			;56d0   ; la X
	inc hl			;56d1
	ld d,(hl)			;56d2
	push hl			;56d3
	ld a,(0e096h)		;56d4   ; lo que se corrio, con signo
	ld l,a			;56d7
	ld h,000h		;56d8
	rla			;56da
	jr nc,L_56DE		;56db
	dec h			;56dd
L_56DE:
	add hl,de			;56de   ; + X
	ex de,hl			;56df
	pop hl			;56e0
	ld (hl),d			;56e1   ; guardada
	dec hl			;56e2
	ld (hl),e			;56e3
	inc hl			;56e4
	inc hl			;56e5
	push bc			;56e6   ; la Y
	ld c,(hl)			;56e7
	inc hl			;56e8
	ld b,(hl)			;56e9
	push hl			;56ea
	ld a,(0e097h)		;56eb   ; lo que se corrio en Y, con signo
	ld l,a			;56ee
	ld h,000h		;56ef
	rla			;56f1
	jr nc,L_56F5		;56f2
	dec h			;56f4
L_56F5:
	add hl,bc			;56f5   ; + Y
	ld b,h			;56f6
	ld c,l			;56f7
	pop hl			;56f8
	ld (hl),b			;56f9   ; guardada
	dec hl			;56fa
	ld (hl),c			;56fb
	ld a,b			;56fc   ; fuera de pantalla
	or d			;56fd
	jr nz,L_5733		;56fe
	ld a,e			;5700   ; X de 0xA9 o mas
	cp 0a9h		;5701
	jr nc,L_5733		;5703
	ld a,c			;5705   ; Y de 0xE0 o mas
	cp 0e0h		;5706
	jr nc,L_5733		;5708
	sub 018h		;570a   ; la Y del sprite
	inc hl			;570c
	inc hl			;570d
	ld d,(hl)			;570e   ; dibujo
	inc hl			;570f
	ld c,(hl)			;5710   ; color
	push hl			;5711
	ld hl,(0e094h)		;5712   ; a la lista
	ld (hl),a			;5715   ; Y
	inc hl			;5716
	ld (hl),e			;5717   ; X
	inc hl			;5718
	ld (hl),d			;5719   ; dibujo
	inc hl			;571a
	ld (hl),c			;571b   ; color
	inc hl			;571c
	ld (0e094h),hl		;571d   ; fin de la lista
	sub 04fh		;5720   ; tocando al coche...
	cp 011h		;5722
	jr nc,L_5732		;5724
	ld a,e			;5726   ; la X
	sub 050h		;5727
	cp 011h		;5729
	jr nc,L_5732		;572b
	ld a,001h		;572d   ; ...choque
	ld (0e0c9h),a		;572f
L_5732:
	pop hl			;5732   ; HL
L_5733:
	pop bc			;5733
	ld a,l			;5734   ; la siguiente
	and 0f0h		;5735
	add a,010h		;5737
	ld l,a			;5739
	djnz L_56CD		;573a
	ret			;573c
corre_x:		; Suma A (con signo) a la X de pantalla (+9/+10) de los 7 coches de 0xE300
	exx			;573d
	ld e,a			;573e   ; DE = A con signo
	ld d,000h		;573f
	rla			;5741
	jr nc,L_5745		;5742
	dec d			;5744
L_5745:
	ld ix,0e300h		;5745   ; los 7
	ld bc,00010h		;5749
	ld a,007h		;574c
L_574E:
	ld h,(ix+00ah)		;574e   ; la X de pantalla
	ld l,(ix+009h)		;5751   ; la X baja
	add hl,de			;5754   ; + lo que se corrio
	ld (ix+00ah),h		;5755   ; guardada
	ld (ix+009h),l		;5758
	add ix,bc		;575b
	dec a			;575d
	jr nz,L_574E		;575e
	ld a,e			;5760   ; A sigue igual
	exx			;5761
	ret			;5762
corre_y:		; Suma A (con signo) a la Y de pantalla (+0x0B/+0x0C) de los 7 coches de 0xE300
	exx			;5763
	ld e,a			;5764   ; DE = A...
	ld d,000h		;5765
	rla			;5767
	jr nc,L_576B		;5768   ; ...con signo
	dec d			;576a
L_576B:
	ld ix,0e300h		;576b   ; los 7 coches
	ld bc,00010h		;576f
	ld a,007h		;5772
L_5774:
	ld h,(ix+00ch)		;5774   ; la Y de pantalla
	ld l,(ix+00bh)		;5777
	add hl,de			;577a   ; + lo que se corrio
	ld (ix+00ch),h		;577b   ; guardada: alta...
	ld (ix+00bh),l		;577e   ; ...y baja
	add ix,bc		;5781   ; el siguiente
	dec a			;5783   ; los 7
	jr nz,L_5774		;5784
	ld a,e			;5786
	exx			;5787
	ret			;5788

; ----------------------------------------------------------------------
; ===== LOS COCHES ROJOS Y EL HUMO =====
; ----------------------------------------------------------------------
coches_rojos:		; Los 7 coches rojos de 0xE300 (0x10 bytes: +0 estado 0/1/2, +1 espera, +2 cuenta de decisiones, +3/+4 paso fino X, +5 columna, +6/+7 paso fino Y, +8 fila, +9/+0A X de pantalla, +0B/+0C Y, +0D dibujo, +0E color, +0F rumbo); antes, la tregua del principio 0xE09D baja
	ld a,(0e09dh)		;5789   ; la tregua baja hasta 0
	and a			;578c
	jr z,L_5793		;578d
	dec a			;578f
	ld (0e09dh),a		;5790
L_5793:
	ld ix,0e300h		;5793   ; los 7 coches: 6 llamadas y el ultimo cayendo dentro
	call coche_rojo		;5797
	call coche_rojo		;579a
	call coche_rojo		;579d
	call coche_rojo		;57a0
	call coche_rojo		;57a3
	call coche_rojo		;57a6
coche_rojo:		; Un coche rojo (IX): girando (estado 2) solo gira; si no, quieto si no hay velocidad (0xE0C1 a 0) o mientras su espera +1 sea 6 o mas; en el centro de la casilla, cada 2, decide el rumbo hacia el jugador; luego avanza, se pinta y mira los choques
	ld a,(ix+000h)		;57a9
	and a			;57ac
	ret z			;57ad
	cp 002h		;57ae   ; girando por el humo
	jp z,rojo_gira		;57b0
	ld a,(0e0c5h)		;57b3   ; sin gasolina el jugador: se mueven
	and a			;57b6
	jr nz,L_57C1		;57b7
	ld hl,(0e0c1h)		;57b9   ; velocidad 0: quietos
	ld a,h			;57bc
	or l			;57bd
	jp z,rojo_pinta		;57be
L_57C1:
	call rojo_roca		;57c1   ; contra una roca: media vuelta y espera
	ld a,(ix+001h)		;57c4   ; la espera
	dec (ix+001h)		;57c7
	cp 006h		;57ca   ; aun esperando
	jp nc,rojo_pinta		;57cc
	and a			;57cf
	jr nz,L_57D5		;57d0
	inc (ix+001h)		;57d2   ; se queda en 0
L_57D5:
	ld a,(ix+004h)		;57d5   ; el centro de la casilla: paso fino de 0x0A a 0x0E en X y en Y
	sub 00ah		;57d8
	cp 005h		;57da
	jp nc,avanza_rojo		;57dc
	ld a,(ix+007h)		;57df
	sub 00ah		;57e2
	cp 005h		;57e4
	jp nc,avanza_rojo		;57e6
	dec (ix+002h)		;57e9   ; cada dos centros
	jp nz,rumbo_o_giro		;57ec
	ld (ix+002h),002h		;57ef   ; la siguiente vez, a los dos
	ld a,(0e0a4h)		;57f3   ; la distancia al jugador en filas (H) y columnas (D): manda la mayor
	sub (ix+008h)		;57f6
	ld h,a			;57f9
	jr nc,L_57FE		;57fa
	neg		;57fc
L_57FE:
	ld l,a			;57fe
	ld a,(0e0a3h)		;57ff   ; D = columna del jugador - la suya
	sub (ix+005h)		;5802
	ld d,a			;5805
	jr nc,L_580A		;5806
	neg		;5808
L_580A:
	cp l			;580a   ; mas lejos en columnas
	jp nc,L_5837		;580b
	xor a			;580e   ; mas lejos en filas: primero arriba o abajo (nunca media vuelta), luego de lado
	bit 7,h		;580f
	jr nz,L_5815		;5811
	ld a,002h		;5813   ; ...o abajo
L_5815:
	ld c,a			;5815
	sub (ix+00fh)		;5816   ; media vuelta: no
	and 003h		;5819
	cp 002h		;581b
	ld a,c			;581d
	jr z,L_5826		;581e
	call libre_rojo		;5820   ; libre: tomado
	jp nc,toma_rumbo		;5823
L_5826:
	ld a,001h		;5826   ; derecha...
	bit 7,d		;5828
	jr z,L_582E		;582a
	ld a,003h		;582c   ; ...o izquierda
L_582E:
	call libre_rojo		;582e
	jp nc,toma_rumbo		;5831
	jp rumbo_o_giro		;5834
L_5837:
	ld a,001h		;5837   ; mas lejos en columnas: primero de lado, luego arriba o abajo
	ld e,h			;5839
	bit 7,d		;583a
	jr z,L_5840		;583c
	ld a,003h		;583e
L_5840:
	ld c,a			;5840   ; C: el rumbo pedido
	sub (ix+00fh)		;5841   ; contra el de ahora...
	and 003h		;5844
	cp 002h		;5846   ; ...media vuelta: no
	ld a,c			;5848
	jr z,L_5851		;5849
	call libre_rojo		;584b   ; libre: tomado
	jp nc,toma_rumbo		;584e
L_5851:
	xor a			;5851   ; arriba o abajo
	bit 7,e		;5852   ; la fila del jugador...
	jr nz,L_5858		;5854
	ld a,002h		;5856   ; ...mas abajo: abajo
L_5858:
	call libre_rojo		;5858   ; arriba o abajo
	jp nc,toma_rumbo		;585b
rumbo_o_giro:		; Sigue el rumbo +0F si esta libre; si no, a la derecha, a la izquierda y, si no, media vuelta
	ld a,(ix+00fh)		;585e   ; el de ahora
	call libre_rojo		;5861
	jr nc,L_5874		;5864
	inc a			;5866   ; a la derecha
	call libre_rojo		;5867
	jr nc,L_5874		;586a
	inc a			;586c   ; a la izquierda
	inc a			;586d
	call libre_rojo		;586e
	jr nc,L_5874		;5871
	dec a			;5873   ; media vuelta
L_5874:
	and 003h		;5874
	ld (ix+00fh),a		;5876
	jp L_588D		;5879
toma_rumbo:		; El rumbo pedido en A, salvo que sea media vuelta (entonces 0x585E)
	and 003h		;587c
	ld c,a			;587e
	ld a,(ix+00fh)		;587f   ; media vuelta: no
	xor 002h		;5882
	cp c			;5884
	jr z,rumbo_o_giro		;5885
	ld (ix+00fh),c		;5887
avanza_rojo:		; Avanza en su rumbo: el paso fino del otro eje se centra en 0x0C, el del suyo suma o resta la velocidad 0xE0C1 (0x0300 si el jugador va sin gasolina, 0xE0C5), cada 0x18 pasa de casilla y la X o Y de pantalla le sigue
	ld a,(ix+00fh)		;588a   ; el rumbo: bit 0 vertical u horizontal
L_588D:
	rra			;588d
	jp nc,L_5956		;588e
	rra			;5891   ; bit 1
	jr nc,L_58F6		;5892
	ld a,00ch		;5894   ; rumbo 3: el paso fino Y se centra en 0x0C...
	sub (ix+007h)		;5896   ; lo que le falta a la Y fina para el centro
	jr z,L_58B2		;5899   ; ya centrada
	ld (ix+007h),00ch		;589b   ; centrada
	ld e,a			;589f   ; con signo...
	ld d,000h		;58a0
	jr nc,L_58A5		;58a2
	dec d			;58a4
L_58A5:
	ld h,(ix+00ch)		;58a5   ; ...y la Y de pantalla le sigue
	ld l,(ix+00bh)		;58a8   ; la Y de pantalla...
	add hl,de			;58ab   ; ...se mueve lo mismo
	ld (ix+00ch),h		;58ac   ; guardada
	ld (ix+00bh),l		;58af
L_58B2:
	ld de,(0e0c1h)		;58b2   ; la velocidad de los rojos
	ld a,(0e0c5h)		;58b6   ; sin gasolina el jugador, 0x0300
	and a			;58b9
	jr z,L_58BF		;58ba
	ld de,00300h		;58bc
L_58BF:
	ld h,(ix+004h)		;58bf   ; la X fina menos la velocidad
	ld l,(ix+003h)		;58c2   ; la X fina
	and a			;58c5   ; sin acarreo
	ld a,h			;58c6   ; la parte alta de antes
	sbc hl,de		;58c7   ; menos la velocidad
	ld (ix+004h),h		;58c9   ; guardada
	ld (ix+003h),l		;58cc
	sub h			;58cf   ; lo que se movio, en pixeles
	neg		;58d0
	ld e,a			;58d2   ; con signo
	ld d,000h		;58d3
	rla			;58d5
	jr nc,L_58D9		;58d6
	dec d			;58d8
L_58D9:
	bit 7,h		;58d9   ; por debajo de 0: la casilla de la izquierda
	jr z,L_58E6		;58db
	ld a,h			;58dd   ; + 0x18...
	add a,018h		;58de
	ld (ix+004h),a		;58e0
	dec (ix+005h)		;58e3   ; ...en la columna de la izquierda
L_58E6:
	ld h,(ix+00ah)		;58e6   ; la X de pantalla
	ld l,(ix+009h)		;58e9
	add hl,de			;58ec   ; la X de pantalla, lo mismo
	ld (ix+009h),l		;58ed   ; guardada
	ld (ix+00ah),h		;58f0
	jp rojo_pinta		;58f3
L_58F6:
	ld a,00ch		;58f6   ; rumbo 1: Y centrada
	sub (ix+007h)		;58f8   ; lo que falta para el centro
	jr z,L_5914		;58fb
	ld (ix+007h),00ch		;58fd   ; centrada
	ld e,a			;5901   ; con signo
	ld d,000h		;5902
	jr nc,L_5907		;5904
	dec d			;5906
L_5907:
	ld h,(ix+00ch)		;5907
	ld l,(ix+00bh)		;590a
	add hl,de			;590d   ; la Y de pantalla
	ld (ix+00ch),h		;590e
	ld (ix+00bh),l		;5911
L_5914:
	ld de,(0e0c1h)		;5914   ; la velocidad de los rojos
	ld a,(0e0c5h)		;5918
	and a			;591b
	jr z,L_5921		;591c
	ld de,00300h		;591e
L_5921:
	ld h,(ix+004h)		;5921   ; la X fina mas la velocidad
	ld l,(ix+003h)		;5924   ; la X fina
	ld a,h			;5927   ; la parte alta de antes
	add hl,de			;5928   ; mas la velocidad
	ld (ix+004h),h		;5929   ; guardada
	ld (ix+003h),l		;592c
	sub h			;592f
	neg		;5930
	ld e,a			;5932   ; con signo
	ld d,000h		;5933
	rla			;5935
	jr nc,L_5939		;5936
	dec d			;5938
L_5939:
	ld a,h			;5939   ; 0x18 o mas: la casilla de la derecha
	cp 018h		;593a
	jr c,L_5946		;593c
	sub 018h		;593e   ; - 0x18...
	ld (ix+004h),a		;5940
	inc (ix+005h)		;5943   ; ...en la de la derecha
L_5946:
	ld h,(ix+00ah)		;5946
	ld l,(ix+009h)		;5949
	add hl,de			;594c   ; la X de pantalla
	ld (ix+009h),l		;594d   ; guardada
	ld (ix+00ah),h		;5950
	jp rojo_pinta		;5953
L_5956:
	rra			;5956
	jr c,L_59BB		;5957
	ld a,00ch		;5959   ; rumbo 0: X centrada
	sub (ix+004h)		;595b   ; lo que falta a la X fina para el centro
	jr z,L_5977		;595e
	ld (ix+004h),00ch		;5960   ; centrada
	ld e,a			;5964   ; con signo
	ld d,000h		;5965
	jr nc,L_596A		;5967
	dec d			;5969
L_596A:
	ld h,(ix+00ah)		;596a
	ld l,(ix+009h)		;596d
	add hl,de			;5970   ; la X de pantalla
	ld (ix+00ah),h		;5971
	ld (ix+009h),l		;5974
L_5977:
	ld de,(0e0c1h)		;5977   ; la velocidad de los rojos
	ld a,(0e0c5h)		;597b
	and a			;597e
	jr z,L_5984		;597f
	ld de,00300h		;5981
L_5984:
	ld h,(ix+007h)		;5984   ; la Y fina menos la velocidad
	ld l,(ix+006h)		;5987   ; la Y fina
	and a			;598a
	ld a,h			;598b   ; la parte alta de antes
	sbc hl,de		;598c   ; menos la velocidad
	ld (ix+007h),h		;598e   ; guardada
	ld (ix+006h),l		;5991
	sub h			;5994
	neg		;5995
	ld e,a			;5997   ; con signo
	ld d,000h		;5998
	rla			;599a
	jr nc,L_599E		;599b
	dec d			;599d
L_599E:
	bit 7,h		;599e   ; por debajo de 0: la de arriba
	jr z,L_59AB		;59a0
	ld a,h			;59a2   ; + 0x18...
	add a,018h		;59a3
	ld (ix+007h),a		;59a5
	dec (ix+008h)		;59a8   ; ...en la fila de arriba
L_59AB:
	ld h,(ix+00ch)		;59ab   ; la Y de pantalla
	ld l,(ix+00bh)		;59ae
	add hl,de			;59b1   ; la Y de pantalla
	ld (ix+00bh),l		;59b2   ; guardada
	ld (ix+00ch),h		;59b5
	jp rojo_pinta		;59b8
L_59BB:
	ld a,00ch		;59bb   ; rumbo 2: X centrada
	sub (ix+004h)		;59bd   ; lo que falta para el centro
	jr z,L_59D9		;59c0
	ld (ix+004h),00ch		;59c2   ; centrada
	ld e,a			;59c6   ; con signo
	ld d,000h		;59c7
	jr nc,L_59CC		;59c9
	dec d			;59cb
L_59CC:
	ld h,(ix+00ah)		;59cc
	ld l,(ix+009h)		;59cf
	add hl,de			;59d2   ; la X de pantalla
	ld (ix+00ah),h		;59d3
	ld (ix+009h),l		;59d6
L_59D9:
	ld de,(0e0c1h)		;59d9   ; la velocidad de los rojos
	ld a,(0e0c5h)		;59dd
	and a			;59e0
	jr z,L_59E6		;59e1
	ld de,00300h		;59e3
L_59E6:
	ld h,(ix+007h)		;59e6   ; la Y fina mas la velocidad
	ld l,(ix+006h)		;59e9   ; la Y fina
	ld a,h			;59ec   ; la parte alta de antes
	add hl,de			;59ed   ; mas la velocidad
	ld (ix+007h),h		;59ee   ; guardada
	ld (ix+006h),l		;59f1
	sub h			;59f4
	neg		;59f5
	ld e,a			;59f7   ; con signo
	ld d,000h		;59f8
	rla			;59fa
	jr nc,L_59FE		;59fb
	dec d			;59fd
L_59FE:
	ld a,h			;59fe   ; la de abajo
	cp 018h		;59ff
	jr c,L_5A0B		;5a01
	sub 018h		;5a03   ; - 0x18...
	ld (ix+007h),a		;5a05
	inc (ix+008h)		;5a08   ; ...en la de abajo
L_5A0B:
	ld h,(ix+00ch)		;5a0b
	ld l,(ix+00bh)		;5a0e
	add hl,de			;5a11   ; la Y de pantalla
	ld (ix+00bh),l		;5a12   ; guardada
	ld (ix+00ch),h		;5a15
	jp rojo_pinta		;5a18
rojo_gira:		; Girando por el humo: la espera +1 baja; cada dos, el dibujo da un paso de 4; al acabar, estado 1
	ld a,(ix+001h)		;5a1b   ; la espera...
	dec a			;5a1e
	jr z,L_5A38		;5a1f   ; ...acabada: estado 1
	ld (ix+001h),a		;5a21
	and 001h		;5a24   ; cada dos...
	jr nz,rojo_pinta		;5a26
	ld a,(ix+00dh)		;5a28   ; ...el dibujo da un paso de 4
	add a,004h		;5a2b
	cp 030h		;5a2d   ; 0x30: vuelta entera
	jr c,L_5A32		;5a2f
	xor a			;5a31
L_5A32:
	ld (ix+00dh),a		;5a32
	jp rojo_pinta		;5a35
L_5A38:
	ld (ix+000h),001h		;5a38   ; a la marcha normal
rojo_pinta:		; Si se ve en la ventana: a la lista de sprites; contra el jugador (a menos de 0x11, sin tregua 0xE09D) 0xE0C9 = choque; contra una nube de 0xE400 (a menos de 5): la nube se va y el coche gira 0x78 pasos en sentido contrario; si no, cada dos pasos el dibujo se acerca a su rumbo
	ld a,(ix+00ah)		;5a3c   ; fuera de pantalla: no se pinta
	or (ix+00ch)		;5a3f
	jp nz,rojo_choca_rojo		;5a42
	ld a,(ix+009h)		;5a45   ; la X de pantalla
	cp 0a9h		;5a48
	jp nc,rojo_choca_rojo		;5a4a
	ld d,a			;5a4d
	ld a,(ix+00bh)		;5a4e   ; la Y de pantalla
	ld e,a			;5a51
	cp 0e0h		;5a52
	jp nc,rojo_choca_rojo		;5a54
	ld (ix+002h),001h		;5a57   ; visible: decide en el siguiente centro
	sub 018h		;5a5b   ; la Y del sprite
	ld hl,(0e094h)		;5a5d   ; a la lista
	ld (hl),a			;5a60
	inc hl			;5a61
	ld (hl),d			;5a62
	inc hl			;5a63
	ld c,(ix+00dh)		;5a64   ; dibujo
	ld (hl),c			;5a67
	inc hl			;5a68
	ld b,(ix+00eh)		;5a69   ; color
	ld (hl),b			;5a6c
	inc hl			;5a6d
	ld (0e094h),hl		;5a6e   ; fin de la lista
	sub 04fh		;5a71   ; tocando al jugador...
	cp 011h		;5a73
	jr nc,L_5A89		;5a75   ; lejos en Y
	ld a,d			;5a77   ; la X
	sub 050h		;5a78
	cp 011h		;5a7a
	jr nc,L_5A89		;5a7c   ; lejos en X
	ld a,(0e09dh)		;5a7e   ; ...sin tregua...
	and a			;5a81
	jr nz,L_5A89		;5a82
	ld a,001h		;5a84   ; ...choque
	ld (0e0c9h),a		;5a86
L_5A89:
	ex de,hl			;5a89
	ld iy,0e400h		;5a8a   ; las 9 nubes
	ld b,009h		;5a8e   ; las 9 nubes
L_5A90:
	ld a,(iy+000h)		;5a90   ; la nube...
	and a			;5a93
	jr z,L_5AC7		;5a94   ; ...vacia: la siguiente
	ld a,(iy+003h)		;5a96   ; la X de la nube...
	sub h			;5a99
	add a,004h		;5a9a
	cp 009h		;5a9c
	jr nc,L_5AC7		;5a9e   ; lejos en X
	ld a,(iy+005h)		;5aa0   ; ...y la Y, a menos de 5
	sub l			;5aa3
	add a,004h		;5aa4
	cp 009h		;5aa6
	jr nc,L_5AC7		;5aa8   ; lejos en Y
	ld (iy+000h),000h		;5aaa   ; la nube se va
	ld (ix+000h),002h		;5aae   ; girando
	ld a,(ix+00fh)		;5ab2   ; en sentido contrario
	add a,002h		;5ab5
	and 003h		;5ab7
	ld (ix+00fh),a		;5ab9
	ld (ix+001h),078h		;5abc   ; 120 pasos
	ld (ix+002h),003h		;5ac0   ; 3: decidira en cuanto llegue a un centro
	jp L_5B1E		;5ac4
L_5AC7:
	ld de,00010h		;5ac7   ; la nube siguiente
	add iy,de		;5aca
	djnz L_5A90		;5acc
	ld a,(ix+000h)		;5ace   ; girando: no endereza el dibujo
	cp 002h		;5ad1
	jp z,L_5B1E		;5ad3
	ld a,(0e087h)		;5ad6   ; cada dos pasos
	rra			;5ad9
	jr nc,rojo_choca_rojo		;5ada
	ld a,(ix+00fh)		;5adc   ; el dibujo hacia su rumbo, como el del jugador
	and 003h		;5adf
	ld b,a			;5ae1
	add a,a			;5ae2   ; rumbo * 12...
	add a,b			;5ae3
	add a,a			;5ae4
	add a,a			;5ae5
	sub c			;5ae6   ; ...menos el dibujo de ahora
	jr z,rojo_choca_rojo		;5ae7   ; ya mira a su rumbo
	jr nc,L_5AED		;5ae9   ; 0 a 0x2F
	add a,030h		;5aeb
L_5AED:
	cp 018h		;5aed   ; mas de media vuelta: hacia atras
	jr c,L_5AFE		;5aef
	ld a,c			;5af1   ; un paso atras...
	sub 004h		;5af2
	jr nc,L_5AF8		;5af4
	ld a,02ch		;5af6   ; ...del 0 al 0x2C
L_5AF8:
	ld (ix+00dh),a		;5af8
	jp rojo_choca_rojo		;5afb
L_5AFE:
	ld a,c			;5afe   ; un paso adelante...
	add a,004h		;5aff
	cp 030h		;5b01
	jr c,L_5B06		;5b03
	xor a			;5b05   ; ...del 0x2C al 0
L_5B06:
	ld (ix+00dh),a		;5b06
rojo_choca_rojo:		; Contra los coches rojos de detras en la tabla (a menos de 0x0C): los dos dan media vuelta (el segundo solo si no iba ya asi) y esperan 0x78
	ld a,(ix+001h)		;5b09   ; esperando: no choca con los otros
	and a			;5b0c
	jr nz,L_5B1E		;5b0d
	push ix		;5b0f   ; IY: el siguiente coche
	pop iy		;5b11
L_5B13:
	ld de,00010h		;5b13   ; el siguiente
	add iy,de		;5b16
	ld a,(iy+000h)		;5b18   ; vacio: se acabo
	and a			;5b1b
	jr nz,L_5B24		;5b1c
L_5B1E:
	ld de,00010h		;5b1e   ; el coche siguiente
	add ix,de		;5b21
	ret			;5b23
L_5B24:
	ld h,(ix+00ah)		;5b24   ; X: la diferencia + 12...
	ld l,(ix+009h)		;5b27
	ld d,(iy+00ah)		;5b2a   ; X del otro
	ld e,(iy+009h)		;5b2d
	and a			;5b30
	sbc hl,de		;5b31   ; la resta
	ld de,0000ch		;5b33
	add hl,de			;5b36
	ld a,h			;5b37   ; ...entre 0 y 0x18
	and a			;5b38
	jr nz,L_5B13		;5b39
	ld a,l			;5b3b
	cp 019h		;5b3c   ; ...si no, el siguiente
	jr nc,L_5B13		;5b3e
	ld h,(ix+00ch)		;5b40   ; Y: lo mismo
	ld l,(ix+00bh)		;5b43
	ld d,(iy+00ch)		;5b46   ; Y del otro
	ld e,(iy+00bh)		;5b49
	and a			;5b4c
	sbc hl,de		;5b4d   ; la resta
	ld de,0000ch		;5b4f
	add hl,de			;5b52
	ld a,h			;5b53   ; entre -12 y +12
	and a			;5b54
	jr nz,L_5B13		;5b55
	ld a,l			;5b57
	cp 019h		;5b58
	jr nc,L_5B13		;5b5a
	ld a,(ix+00fh)		;5b5c   ; media vuelta y espera
	xor 002h		;5b5f
	ld (ix+00fh),a		;5b61   ; media vuelta
	ld (ix+001h),078h		;5b64   ; 120 pasos de espera
	ld (ix+002h),003h		;5b68   ; decide en el siguiente centro
	ld a,(iy+00fh)		;5b6c   ; el otro, al reves que este...
	xor 002h		;5b6f
	cp (ix+00fh)		;5b71   ; ...salvo que ya lo fuera
	jr z,L_5B79		;5b74
	ld (iy+00fh),a		;5b76   ; el otro: media vuelta
L_5B79:
	ld (iy+001h),078h		;5b79   ; y espera
	ld (iy+002h),003h		;5b7d   ; decide en el siguiente centro
	jp L_5B13		;5b81   ; y sigue con el siguiente
rojo_roca:		; Un coche rojo sin espera contra una roca de 0xE200 (a menos de 0x0C): media vuelta y espera 0x78
	ld a,(ix+001h)		;5b84   ; esperando: no
	and a			;5b87
	ret nz			;5b88
	ld a,(0e09ch)		;5b89   ; sin rocas en la ronda
	and a			;5b8c
	ret z			;5b8d
	ld b,a			;5b8e   ; cuantas
	ld iy,0e200h		;5b8f   ; las rocas
L_5B93:
	ld h,(ix+00ah)		;5b93   ; X: la diferencia + 12
	ld l,(ix+009h)		;5b96
	ld d,(iy+004h)		;5b99   ; X de la roca
	ld e,(iy+003h)		;5b9c
	and a			;5b9f
	sbc hl,de		;5ba0   ; la resta
	ld de,0000ch		;5ba2
	add hl,de			;5ba5
	ld a,h			;5ba6   ; entre -12 y +12
	and a			;5ba7
	jr nz,L_5BDC		;5ba8
	ld a,l			;5baa
	cp 019h		;5bab
	jr nc,L_5BDC		;5bad
	ld h,(ix+00ch)		;5baf   ; Y
	ld l,(ix+00bh)		;5bb2
	ld d,(iy+006h)		;5bb5   ; Y de la roca
	ld e,(iy+005h)		;5bb8
	and a			;5bbb
	sbc hl,de		;5bbc   ; la resta
	ld de,0000ch		;5bbe
	add hl,de			;5bc1
	ld a,h			;5bc2   ; entre -12 y +12
	and a			;5bc3
	jr nz,L_5BDC		;5bc4
	ld a,l			;5bc6
	cp 019h		;5bc7
	jr nc,L_5BDC		;5bc9
	ld a,(ix+00fh)		;5bcb   ; media vuelta y espera
	xor 002h		;5bce
	ld (ix+00fh),a		;5bd0   ; media vuelta
	ld (ix+001h),078h		;5bd3   ; 120 pasos
	ld (ix+002h),003h		;5bd7   ; decide en el siguiente centro
	ret			;5bdb
L_5BDC:
	ld de,00010h		;5bdc   ; la roca siguiente
	add iy,de		;5bdf
	djnz L_5B93		;5be1
	ret			;5be3
libre_rojo:		; La casilla de al lado del coche rojo IX en el rumbo A: acarreo = pared (0x4B86); A queda igual
	ld c,a			;5be4   ; C: el rumbo
	ld h,(ix+005h)		;5be5   ; columna y fila del coche
	ld l,(ix+008h)		;5be8
	rra			;5beb   ; bit 0: horizontal
	jr nc,L_5BF9		;5bec
	rra			;5bee   ; 3: izquierda
	jr nc,L_5BF5		;5bef   ; bit 1
	dec h			;5bf1
	jp L_5C01		;5bf2
L_5BF5:
	inc h			;5bf5   ; 1: derecha
	jp L_5C01		;5bf6
L_5BF9:
	rra			;5bf9   ; 2: abajo
	jr c,L_5C00		;5bfa
	dec l			;5bfc   ; 0: arriba
	jp L_5C01		;5bfd
L_5C00:
	inc l			;5c00
L_5C01:
	call es_pared		;5c01   ; acarreo: pared
	ld a,c			;5c04   ; A, el rumbo
	ret			;5c05
humo:		; Mientras queden nubes por soltar (0xE0A7), en el centro de la casilla y sin otra nube en el sitio del coche: una nube nueva en la tabla 0xE400 (9, en rueda; X 0x58, Y 0x6F de pantalla), y suena 0xE550
	ld a,(0e0a7h)		;5c06   ; sin nubes por soltar
	and a			;5c09
	ret z			;5c0a
	ld a,(0e089h)		;5c0b   ; el paso fino X...
	and a			;5c0e
	jp p,L_5C14		;5c0f   ; positivo
	neg		;5c12
L_5C14:
	sub 00ah		;5c14   ; ...entre -14 y +14
	cp 005h		;5c16
	ret nc			;5c18
	ld a,(0e08bh)		;5c19   ; el Y
	and a			;5c1c
	jp p,L_5C22		;5c1d   ; positivo
	neg		;5c20
L_5C22:
	sub 00ah		;5c22
	cp 005h		;5c24
	ret nc			;5c26
	ld a,(0e0a3h)		;5c27   ; la casilla del coche
	ld d,a			;5c2a
	ld a,(0e0a4h)		;5c2b
	ld e,a			;5c2e
	ld hl,0e400h		;5c2f   ; las 9 nubes
	ld b,009h		;5c32   ; 9
L_5C34:
	ld a,(hl)			;5c34   ; vacia: la siguiente
	and a			;5c35
	jr z,L_5C4A		;5c36
	inc hl			;5c38
	inc hl			;5c39
	inc hl			;5c3a
	ld a,(hl)			;5c3b   ; su X: en el sitio del coche (0x50-0x5F)...
	sub 050h		;5c3c
	cp 010h		;5c3e
	jr nc,L_5C4A		;5c40
	inc hl			;5c42
	inc hl			;5c43
	ld a,(hl)			;5c44   ; ...y su Y (0x67-0x76): ya hay una
	sub 067h		;5c45
	cp 010h		;5c47
	ret c			;5c49
L_5C4A:
	ld a,l			;5c4a   ; la siguiente
	and 0f0h		;5c4b
	add a,010h		;5c4d
	ld l,a			;5c4f
	djnz L_5C34		;5c50
	ld hl,(0e0a8h)		;5c52   ; la siguiente de la rueda
	ld bc,00010h		;5c55
	add hl,bc			;5c58
	ld a,(0e0aah)		;5c59   ; tras la 9a, la 1a
	inc a			;5c5c
	cp 009h		;5c5d
	jr nz,L_5C65		;5c5f
	xor a			;5c61
	ld hl,0e400h		;5c62   ; la primera
L_5C65:
	ld (0e0a8h),hl		;5c65   ; la ultima usada
	ld (0e0aah),a		;5c68
	ld (hl),001h		;5c6b   ; viva
	inc hl			;5c6d
	ld (hl),d			;5c6e   ; columna
	inc hl			;5c6f
	ld (hl),e			;5c70   ; fila
	inc hl			;5c71
	ld (hl),058h		;5c72   ; X 0x0058
	inc hl			;5c74
	ld (hl),000h		;5c75
	inc hl			;5c77
	ld (hl),06fh		;5c78   ; Y 0x006F
	inc hl			;5c7a
	ld (hl),000h		;5c7b   ; (alta)
	ld hl,0e0a7h		;5c7d   ; una menos por soltar
	dec (hl)			;5c80
	ld a,001h		;5c81   ; el sonido del humo
	ld (0e550h),a		;5c83
	ret			;5c86
nubes:		; Las nubes se corren con el mapa; las que se salen de la ventana se borran; las demas a la lista de sprites (dibujo 0x40, color 15)
	ld ix,0e400h		;5c87
	ld b,009h		;5c8b   ; 9 nubes
L_5C8D:
	ld a,(ix+000h)		;5c8d
	and a			;5c90
	jr z,L_5CE6		;5c91   ; vacia
	ld a,(0e096h)		;5c93   ; la X, mas lo que se corrio el mapa
	ld e,a			;5c96
	ld d,000h		;5c97
	rla			;5c99   ; con signo
	jr nc,L_5C9D		;5c9a
	dec d			;5c9c
L_5C9D:
	ld l,(ix+003h)		;5c9d
	ld h,(ix+004h)		;5ca0
	add hl,de			;5ca3   ; + la X
	ld (ix+004h),h		;5ca4   ; guardada
	ld (ix+003h),l		;5ca7
	ld a,h			;5caa   ; fuera: se borra
	and a			;5cab
	jr nz,L_5CEE		;5cac
	ld a,l			;5cae
	cp 0a9h		;5caf
	jr nc,L_5CEE		;5cb1
	ld c,l			;5cb3
	ld a,(0e097h)		;5cb4   ; la Y
	ld e,a			;5cb7
	ld d,000h		;5cb8
	rla			;5cba   ; con signo
	jr nc,L_5CBE		;5cbb
	dec d			;5cbd
L_5CBE:
	ld l,(ix+005h)		;5cbe
	ld h,(ix+006h)		;5cc1
	add hl,de			;5cc4   ; + la Y
	ld (ix+005h),l		;5cc5   ; guardada
	ld (ix+006h),h		;5cc8
	ld a,h			;5ccb
	and a			;5ccc
	jr nz,L_5CEE		;5ccd
	ld a,l			;5ccf
	cp 0e0h		;5cd0
	jr nc,L_5CEE		;5cd2
	sub 018h		;5cd4   ; la Y del sprite
	ld hl,(0e094h)		;5cd6
	ld (hl),a			;5cd9
	inc hl			;5cda   ; X
	ld (hl),c			;5cdb
	inc hl			;5cdc
	ld (hl),040h		;5cdd   ; dibujo 0x40
	inc hl			;5cdf
	ld (hl),00fh		;5ce0   ; color 15
	inc hl			;5ce2
	ld (0e094h),hl		;5ce3   ; fin de la lista
L_5CE6:
	ld de,00010h		;5ce6   ; la siguiente
	add ix,de		;5ce9
	djnz L_5C8D		;5ceb
	ret			;5ced
L_5CEE:
	ld (ix+000h),000h		;5cee   ; fuera de pantalla: se borra
	ld de,00010h		;5cf2
	add ix,de		;5cf5
	djnz L_5C8D		;5cf7
	ret			;5cf9

; ----------------------------------------------------------------------
; DATOS spr_coche: El coche en 3 dibujos de 16x16 (0x60 bytes: de frente y
;   girando); 0x4D0E saca los otros 9 girandolos un cuarto de vuelta: los 12
;   dibujos de 0x3000 (0, 4 ... 0x2C)
;   0x5cfa..0x5d5a  (96 bytes)
DATA_spr_coche:
	defb 001h,003h,077h,07fh,077h,003h,003h,002h,006h,0eeh,0eeh,0feh,0efh,0e7h,002h,002h	; 5cfa  ..w.w...........
	defb 080h,0c0h,0eeh,0feh,0eeh,0c0h,0c0h,040h,060h,077h,077h,07fh,0f7h,0e7h,040h,040h	; 5d0a  .......@`ww...@@
	defb 006h,00eh,00fh,00ch,000h,071h,073h,0f2h,0feh,0fch,018h,01ch,01fh,017h,014h,004h	; 5d1a  .....qs.........
	defb 000h,070h,0f8h,0f8h,0ffh,0ffh,0ffh,066h,020h,060h,0c0h,0f8h,0f8h,0f8h,070h,070h	; 5d2a  .p.....f `....pp
	defb 000h,000h,000h,038h,0f8h,0fbh,0feh,03ch,030h,031h,0fbh,01fh,07fh,003h,003h,003h	; 5d3a  ...8...<01......
	defb 070h,0f0h,0f0h,07ch,07eh,0feh,0feh,07ch,064h,0c7h,00fh,00eh,0e0h,0e0h,0e0h,080h	; 5d4a  p..|~..|d.......

; ----------------------------------------------------------------------
; DATOS spr_objetos: Los sprites de 0x3180 (dibujos 0x30-0x4F): la bandera
;   0x30, la L (da gasolina) 0x34, la S (dobla) 0x38, la roca 0x3C, la nube
;   0x40, el cartel BANG del choque 0x44. Se copian 0x100 bytes: los 0x40
;   ultimos son los primeros de 0x5E1A
;   0x5d5a..0x5e1a  (192 bytes)
DATA_spr_objetos:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,001h,001h,000h,000h,000h,000h	; 5d5a  ................
	defb 000h,080h,0e0h,0f8h,0feh,0f8h,0e0h,080h,080h,080h,0c0h,0c0h,000h,000h,000h,000h	; 5d6a  ................
	defb 000h,060h,060h,060h,060h,060h,060h,07eh,000h,000h,001h,001h,000h,000h,000h,000h	; 5d7a  .``````~........
	defb 000h,080h,0e0h,0f8h,0feh,0f8h,0e0h,080h,080h,080h,0c0h,0c0h,000h,000h,000h,000h	; 5d8a  ................
	defb 000h,03ch,066h,060h,03ch,006h,066h,03ch,000h,000h,001h,001h,000h,000h,000h,000h	; 5d9a  .<f`<.f<........
	defb 000h,080h,0e0h,0f8h,0feh,0f8h,0e0h,080h,080h,080h,0c0h,0c0h,000h,000h,000h,000h	; 5daa  ................
	defb 000h,010h,041h,061h,003h,033h,037h,007h,01fh,03fh,03fh,07fh,07fh,07fh,03fh,00fh	; 5dba  ..Aa.37..??...?.
	defb 000h,0e0h,0f0h,0f8h,0fch,0fch,0fch,0fch,0feh,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0c6h	; 5dca  ................
	defb 000h,019h,03fh,03fh,07fh,07fh,07fh,07fh,03fh,07fh,07fh,03fh,03fh,01fh,00eh,000h	; 5dda  ..??....?..??...
	defb 000h,014h,0beh,0ffh,0feh,0feh,0fch,0fch,0feh,0ffh,0ffh,0ffh,0feh,0bch,018h,000h	; 5dea  ................
	defb 099h,045h,0b3h,010h,0c6h,0a9h,0a9h,0cfh,0a9h,0a9h,0c9h,000h,0b7h,065h,04dh,099h	; 5dfa  .E...........eM.
	defb 027h,05ch,091h,000h,053h,054h,074h,075h,075h,055h,057h,000h,0b5h,056h,052h,049h	; 5e0a  '\..STtuuUW..VRI

; ----------------------------------------------------------------------
; DATOS spr_puntos: Los sprites de 0x3400 (dibujos 0x80-0xD4): las
;   puntuaciones de las banderas (0x80 + 8 por cada una, +4 dobladas) y el
;   GAME OVER (0xD0, 0xD4)
;   0x5e1a..0x60da  (704 bytes)
DATA_spr_puntos:
	defb 000h,011h,032h,012h,012h,012h,012h,039h,000h,000h,000h,000h,000h,000h,000h,000h	; 5e1a  ..2....9........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5e2a  ..RRRRR.........
	defb 000h,011h,032h,012h,012h,012h,012h,039h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5e3a  ..2....9........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5e4a  ..RRRRR..8DD.. |
	defb 000h,071h,08ah,08ah,012h,022h,042h,0f9h,000h,000h,000h,000h,000h,000h,000h,000h	; 5e5a  .q..."B.........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5e6a  ..RRRRR.........
	defb 000h,071h,08ah,08ah,012h,022h,042h,0f9h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5e7a  .q..."B.........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5e8a  ..RRRRR..8DD.. |
	defb 000h,071h,08ah,00ah,032h,00ah,08ah,071h,000h,000h,000h,000h,000h,000h,000h,000h	; 5e9a  .q..2..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5eaa  ..RRRRR.........
	defb 000h,071h,08ah,00ah,032h,00ah,08ah,071h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5eba  .q..2..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5eca  ..RRRRR..8DD.. |
	defb 000h,011h,032h,052h,092h,0fah,012h,011h,000h,000h,000h,000h,000h,000h,000h,000h	; 5eda  ..2R............
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5eea  ..RRRRR.........
	defb 000h,011h,032h,052h,092h,0fah,012h,011h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5efa  ..2R............
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5f0a  ..RRRRR..8DD.. |
	defb 000h,0f9h,082h,0f2h,00ah,00ah,08ah,071h,000h,000h,000h,000h,000h,000h,000h,000h	; 5f1a  .......q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5f2a  ..RRRRR.........
	defb 000h,0f9h,082h,0f2h,00ah,00ah,08ah,071h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5f3a  .......q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5f4a  ..RRRRR..8DD.. |
	defb 000h,071h,08ah,082h,0f2h,08ah,08ah,071h,000h,000h,000h,000h,000h,000h,000h,000h	; 5f5a  .q.....q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5f6a  ..RRRRR.........
	defb 000h,071h,08ah,082h,0f2h,08ah,08ah,071h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5f7a  .q.....q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5f8a  ..RRRRR..8DD.. |
	defb 000h,0f9h,00ah,00ah,012h,022h,022h,021h,000h,000h,000h,000h,000h,000h,000h,000h	; 5f9a  .....""!........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5faa  ..RRRRR.........
	defb 000h,0f9h,00ah,00ah,012h,022h,022h,021h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5fba  .....""!........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 5fca  ..RRRRR..8DD.. |
	defb 000h,071h,08ah,08ah,072h,08ah,08ah,071h,000h,000h,000h,000h,000h,000h,000h,000h	; 5fda  .q..r..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 5fea  ..RRRRR.........
	defb 000h,071h,08ah,08ah,072h,08ah,08ah,071h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 5ffa  .q..r..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 600a  ..RRRRR..8DD.. |
	defb 000h,071h,08ah,08ah,07ah,00ah,08ah,071h,000h,000h,000h,000h,000h,000h,000h,000h	; 601a  .q..z..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,000h,000h,000h,000h,000h,000h,000h	; 602a  ..RRRRR.........
	defb 000h,071h,08ah,08ah,07ah,00ah,08ah,071h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 603a  .q..z..q........
	defb 000h,08ch,052h,052h,052h,052h,052h,08ch,000h,038h,044h,044h,008h,010h,020h,07ch	; 604a  ..RRRRR..8DD.. |
	defb 000h,098h,0a5h,0a5h,0a5h,0a5h,0a5h,098h,000h,000h,000h,000h,000h,000h,000h,000h	; 605a  ................
	defb 000h,0c6h,029h,029h,029h,029h,029h,0c6h,000h,000h,000h,000h,000h,000h,000h,000h	; 606a  ..))))).........
	defb 000h,098h,0a5h,0a5h,0a5h,0a5h,0a5h,098h,000h,000h,011h,00ah,004h,00ah,011h,000h	; 607a  ................
	defb 000h,0c6h,029h,029h,029h,029h,029h,0c6h,000h,038h,044h,044h,008h,010h,020h,07ch	; 608a  ..)))))..8DD.. |
	defb 01fh,030h,060h,067h,063h,033h,01fh,000h,03eh,063h,063h,063h,063h,063h,03eh,000h	; 609a  .0`gc3..>ccccc>.
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h,063h,063h,063h,077h,03eh,01ch,008h,000h	; 60aa  .6cc.cc.cccw>...
	defb 063h,077h,07fh,07fh,06bh,063h,063h,000h,03fh,030h,030h,03eh,030h,030h,03fh,000h	; 60ba  cw..kcc.?00>00?.
	defb 03fh,030h,030h,03eh,030h,030h,03fh,000h,07eh,063h,063h,067h,07ch,06eh,067h,000h	; 60ca  ?00>00?.~ccg|ng.

; ----------------------------------------------------------------------
; DATOS pat_00: Los patrones de los caracteres 0x00-0x1F: las cifras 0-9 en
;   0x00-0x09 y el logotipo "namcot" en 0x10-0x17
;   0x60da..0x619a  (192 bytes)
DATA_pat_00:
	defb 01ch,026h,063h,063h,063h,032h,01ch,000h,00ch,01ch,00ch,00ch,00ch,00ch,03fh,000h	; 60da  .&ccc2........?.
	defb 03eh,063h,007h,01eh,03ch,070h,07fh,000h,03fh,006h,00ch,017h,003h,063h,03eh,000h	; 60ea  >c..<p..?....c>.
	defb 00eh,01eh,036h,066h,07fh,006h,006h,000h,07eh,060h,07eh,003h,003h,063h,03eh,000h	; 60fa  ..6f....~`~..c>.
	defb 01eh,030h,060h,07eh,063h,063h,03eh,000h,07fh,062h,006h,00ch,018h,018h,018h,000h	; 610a  .0`~cc>..b......
	defb 03ch,062h,072h,03ch,04fh,043h,03eh,000h,03eh,063h,063h,03fh,003h,006h,03ch,000h	; 611a  <br<OC>.>cc?..<.
	defb 01ch,036h,063h,063h,07fh,063h,063h,000h,07eh,063h,063h,07eh,063h,063h,07eh,000h	; 612a  .6cc.cc.~cc~cc~.
	defb 01eh,033h,060h,060h,060h,033h,01eh,000h,07ch,066h,063h,063h,063h,066h,07ch,000h	; 613a  .3```3..|fcccf|.
	defb 03fh,030h,030h,03eh,030h,030h,03fh,000h,07fh,060h,060h,07eh,060h,060h,060h,000h	; 614a  ?00>00?..``~```.
	defb 07fh,07fh,060h,060h,060h,060h,060h,060h,087h,0c7h,0c0h,0c7h,0cfh,0cch,0cfh,0c7h	; 615a  ..``````........
	defb 0f1h,0f9h,039h,0f9h,0f9h,039h,0f9h,0f9h,0ffh,0ffh,099h,099h,099h,099h,099h,099h	; 616a  ..9..9..........
	defb 00fh,09fh,098h,098h,098h,098h,09fh,08fh,0e3h,0e7h,006h,006h,006h,006h,0e7h,0e3h	; 617a  ................
	defb 0f8h,0fch,00ch,00ch,00ch,00ch,0fch,0f8h,0ffh,0ffh,018h,018h,018h,018h,018h,018h	; 618a  ................

; ----------------------------------------------------------------------
; DATOS pat_letras: 32 caracteres: el n es la letra 0x40 + n (0x40 blanco,
;   A-Z, [ el (C), ] el punto, _ el guion); copiados a 0x20, 0x40 y 0x60 para
;   tener tres colores
;   0x619a..0x629a  (256 bytes)
DATA_pat_letras:
	defb 000h,000h,000h,000h,000h,000h,000h,000h,01ch,036h,063h,063h,07fh,063h,063h,000h	; 619a  .........6cc.cc.
	defb 07eh,063h,063h,07eh,063h,063h,07eh,000h,01eh,033h,060h,060h,060h,033h,01eh,000h	; 61aa  ~cc~cc~..3```3..
	defb 07ch,066h,063h,063h,063h,066h,07ch,000h,03fh,030h,030h,03eh,030h,030h,03fh,000h	; 61ba  |fcccf|.?00>00?.
	defb 07fh,060h,060h,07eh,060h,060h,060h,000h,01fh,030h,060h,067h,063h,033h,01fh,000h	; 61ca  .``~```..0`gc3..
	defb 063h,063h,063h,07fh,063h,063h,063h,000h,03fh,00ch,00ch,00ch,00ch,00ch,03fh,000h	; 61da  ccc.ccc.?.....?.
	defb 003h,003h,003h,003h,003h,063h,03eh,000h,063h,066h,06ch,078h,07ch,06eh,067h,000h	; 61ea  .....c>.cflx|ng.
	defb 030h,030h,030h,030h,030h,030h,03fh,000h,063h,077h,07fh,07fh,06bh,063h,063h,000h	; 61fa  000000?.cw..kcc.
	defb 063h,073h,07bh,07fh,06fh,067h,063h,000h,03eh,063h,063h,063h,063h,063h,03eh,000h	; 620a  cs{.ogc.>ccccc>.
	defb 07eh,063h,063h,063h,07eh,060h,060h,000h,03eh,063h,063h,063h,06fh,066h,03dh,000h	; 621a  ~ccc~``.>cccof=.
	defb 07eh,063h,063h,067h,07ch,06eh,067h,000h,03ch,066h,060h,03eh,003h,063h,03eh,000h	; 622a  ~ccg|ng.<f`>.c>.
	defb 03fh,00ch,00ch,00ch,00ch,00ch,00ch,000h,063h,063h,063h,063h,063h,063h,03eh,000h	; 623a  ?.......cccccc>.
	defb 063h,063h,063h,077h,03eh,01ch,008h,000h,063h,063h,06bh,07fh,07fh,077h,063h,000h	; 624a  cccw>...cck..wc.
	defb 063h,077h,03eh,01ch,03eh,077h,063h,000h,033h,033h,033h,01eh,00ch,00ch,00ch,000h	; 625a  cw>.>wc.333.....
	defb 07fh,007h,00eh,01ch,038h,070h,07fh,000h,03ch,042h,099h,0a1h,0a1h,099h,042h,03ch	; 626a  ....8p..<B....B<
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,018h,018h,000h	; 627a  ................
	defb 000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,07eh,000h,000h,000h,000h	; 628a  ...........~....

; ----------------------------------------------------------------------
; DATOS pat_titulo: Los patrones 0x80-0xD7 del titulo (el logotipo): se copian
;   0x400 bytes, asi que 0xD8-0xFF salen del codigo que sigue (0x655A...), y
;   el logotipo no los usa
;   0x629a..0x655a  (704 bytes)
DATA_pat_titulo:
	defb 03fh,060h,040h,0c0h,080h,080h,080h,080h,0ffh,000h,000h,000h,000h,000h,000h,000h	; 629a  ?`@.............
	defb 0ffh,001h,000h,000h,000h,000h,000h,000h,000h,0c0h,040h,060h,020h,030h,010h,018h	; 62aa  ..........@` 0..
	defb 000h,000h,000h,000h,000h,000h,000h,000h,00fh,018h,030h,020h,060h,040h,0c0h,080h	; 62ba  ..........0 `@..
	defb 0c0h,070h,010h,018h,008h,00ch,004h,006h,000h,001h,001h,003h,002h,002h,002h,002h	; 62ca  .p..............
	defb 080h,080h,080h,080h,080h,080h,080h,080h,01eh,01fh,01eh,000h,000h,000h,000h,000h	; 62da  ................
	defb 01ch,01ch,01eh,01fh,01fh,01fh,03fh,07fh,001h,001h,003h,002h,002h,086h,084h,0c4h	; 62ea  ......?.........
	defb 082h,007h,007h,007h,00fh,00fh,01fh,000h,003h,003h,003h,001h,081h,081h,080h,000h	; 62fa  ................
	defb 002h,002h,082h,0c2h,0c2h,0e2h,0f2h,0f2h,000h,000h,000h,008h,01ch,01ch,01ch,01ch	; 630a  ................
	defb 003h,001h,000h,000h,000h,000h,000h,000h,0ffh,0ffh,07fh,03fh,03fh,03fh,03fh,03fh	; 631a  ...........?????
	defb 0cch,0e8h,0f8h,0f0h,0f0h,0e0h,0e0h,0c0h,0fah,07ah,07eh,07eh,07eh,07eh,03eh,03eh	; 632a  .........z~~~~>>
	defb 01ch,01ch,01ch,01ch,01ch,01ch,01ch,01ch,03fh,03fh,03fh,03fh,03fh,03eh,03eh,03eh	; 633a  ........?????>>>
	defb 0c0h,080h,080h,000h,000h,000h,000h,000h,03eh,03eh,01eh,01eh,01eh,01eh,00eh,00eh	; 634a  ........>>......
	defb 080h,080h,080h,080h,080h,0c0h,040h,060h,01ch,01ch,01ch,01ch,01ch,01ch,01ch,03eh	; 635a  ......@`.......>
	defb 03ch,03ch,038h,038h,038h,038h,038h,07ch,00eh,00eh,00eh,007h,007h,007h,00fh,01fh	; 636a  <<88888|........
	defb 03fh,03fh,01fh,01fh,00fh,007h,003h,001h,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 637a  ??..............
	defb 0ffh,0ffh,07fh,03fh,01fh,000h,000h,000h,0ffh,0ffh,0ffh,0ffh,0ffh,000h,000h,000h	; 638a  ...?............
	defb 0ffh,080h,000h,000h,000h,000h,000h,000h,0c0h,060h,030h,018h,00ch,00ch,00eh,00fh	; 639a  .........`0.....
	defb 0f0h,018h,008h,00ch,006h,002h,003h,003h,01fh,030h,030h,030h,038h,018h,01ch,00ch	; 63aa  .........0008...
	defb 0f8h,00ch,006h,003h,001h,000h,000h,000h,000h,000h,000h,000h,080h,0c0h,041h,061h	; 63ba  ..............Aa
	defb 00fh,00fh,00fh,00fh,00fh,007h,003h,000h,000h,080h,0c0h,0c0h,0e0h,0e0h,0f0h,010h	; 63ca  ................
	defb 003h,003h,003h,003h,003h,001h,000h,000h,08eh,087h,0c7h,0c3h,0e1h,0f1h,0f8h,008h	; 63da  ................
	defb 000h,000h,000h,080h,0c0h,0c0h,0e0h,0f0h,033h,012h,01eh,00ch,000h,000h,000h,000h	; 63ea  ........3.......
	defb 018h,00ch,00eh,00eh,00fh,00fh,00fh,00fh,00ch,006h,007h,007h,007h,007h,007h,007h	; 63fa  ................
	defb 078h,03ch,01ch,00ch,084h,0c4h,0e4h,0f4h,00fh,00fh,00fh,00fh,00fh,00fh,00fh,00fh	; 640a  x<..............
	defb 007h,007h,007h,007h,007h,007h,007h,007h,0f4h,0fch,0fch,0fch,0fch,0fch,0fch,0fch	; 641a  ................
	defb 000h,000h,000h,000h,000h,000h,080h,0c0h,00fh,00fh,00fh,00fh,00fh,00fh,00fh,01fh	; 642a  ................
	defb 080h,080h,080h,0c0h,0c0h,0c0h,0e0h,0f0h,007h,007h,007h,007h,007h,007h,007h,00fh	; 643a  ................
	defb 0fch,0fch,0fch,0fch,0fch,0fch,0fch,0feh,000h,000h,000h,000h,000h,000h,000h,001h	; 644a  ................
	defb 0ffh,0ffh,0f7h,0f7h,0f7h,0f3h,0f3h,0f1h,0f1h,0f0h,0f0h,0f0h,0f0h,000h,000h,000h	; 645a  ................
	defb 0ffh,0ffh,0ffh,07fh,07fh,000h,000h,000h,00fh,019h,010h,030h,061h,0c1h,083h,007h	; 646a  ...........0a...
	defb 000h,080h,080h,0e0h,0e0h,0f0h,0f0h,0f8h,003h,006h,006h,002h,002h,002h,003h,001h	; 647a  ................
	defb 0f8h,00ch,006h,002h,003h,001h,001h,000h,000h,001h,003h,006h,004h,00ch,098h,0f0h	; 648a  ................
	defb 0f8h,088h,00ch,00ch,00ch,01ch,03ch,03ch,007h,00fh,01fh,01fh,03fh,07fh,07eh,0feh	; 649a  ......<<....?.~.
	defb 0f8h,0fch,0fch,0ffh,080h,000h,000h,000h,001h,001h,001h,0e0h,030h,018h,008h,00ch	; 64aa  ............0...
	defb 080h,080h,0c0h,0e0h,0e0h,0e0h,0f0h,078h,060h,000h,000h,001h,001h,003h,003h,007h	; 64ba  .......x`.......
	defb 07ch,07ch,0fch,0f8h,0f8h,0f0h,0f0h,0e0h,0feh,0feh,0ffh,0ffh,0ffh,0ffh,0ffh,0feh	; 64ca  ||..............
	defb 000h,000h,000h,0ffh,0ffh,07fh,03fh,01fh,00ch,00eh,01eh,0feh,0feh,0feh,0fch,0f8h	; 64da  ......?.........
	defb 078h,070h,070h,030h,020h,020h,060h,040h,003h,003h,001h,001h,001h,000h,000h,000h	; 64ea  xpp0  `@........
	defb 0e0h,0c0h,0c0h,080h,080h,080h,080h,0c0h,0feh,0feh,0feh,0feh,0feh,0feh,0feh,0feh	; 64fa  ................
	defb 000h,000h,001h,001h,003h,002h,006h,004h,0c0h,080h,080h,000h,000h,000h,000h,000h	; 650a  ................
	defb 040h,060h,020h,030h,018h,008h,00ch,006h,00ch,018h,010h,030h,060h,060h,020h,030h	; 651a  @` 0.......0`` 0
	defb 000h,000h,000h,000h,001h,001h,003h,007h,000h,000h,040h,0e0h,0e0h,0f0h,0f8h,0fch	; 652a  ..........@.....
	defb 002h,003h,001h,001h,001h,001h,001h,001h,01fh,01fh,01fh,00fh,00fh,007h,007h,007h	; 653a  ................
	defb 0feh,0feh,0feh,0feh,0feh,000h,000h,000h,003h,003h,001h,001h,000h,000h,000h,000h	; 654a  ................

; ======================================================================
; CODIGO 0x655a..0x65f8  (158 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== EL TITULO Y EL MARCADOR =====
; ----------------------------------------------------------------------
pantalla_titulo:		; El titulo en la pagina 0x0400: borrada, colores de 0x0790, patrones 0x80-0xFF (0x629A) en las dos paginas, el logotipo (0x664A, 7 filas), los marcadores (0xE0B1 puntos, 0xE081 record) y los textos
	ld hl,00400h		;655a   ; la pagina 0x0400 en blanco
	ld bc,00300h		;655d
	ld a,040h		;6560   ; el blanco
	call 00056h		;6562   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	xor a			;6565
	ld (0e08eh),a		;6566   ; se ve la 0x0400
	ld hl,00790h		;6569   ; los colores de 0x80-0xFF: 0x50 (azul claro)
	ld bc,00010h		;656c   ; 16 grupos
	ld a,050h		;656f   ; azul claro sobre transparente
	call 00056h		;6571   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	ld hl,0629ah		;6574   ; los patrones del titulo en las dos paginas
	ld de,00c00h		;6577   ; en 0x0C00...
	ld bc,00400h		;657a   ; ...0x400 bytes, hasta 0xFF
	call 0005ch		;657d   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0629ah		;6580
	ld de,01c00h		;6583   ; en 0x1C00
	ld bc,00400h		;6586
	call 0005ch		;6589   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0664ah		;658c   ; el logotipo, filas 5 a 11
	ld de,004a0h		;658f   ; fila 5
	ld bc,000e0h		;6592   ; 7 filas
	call 0005ch		;6595   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,065f8h		;6598   ; "SCORE      HI-SCORE", fila 0
	ld de,00406h		;659b   ; fila 0, columna 6
	ld bc,00013h		;659e   ; 19 letras
	call 0005ch		;65a1   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e0b1h		;65a4   ; los puntos...
	call cifras		;65a7   ; a cifras
	ld hl,0e1f0h		;65aa   ; ...en la fila 1, columna 3
	ld de,00423h		;65ad   ; fila 1, columna 3
	ld bc,00008h		;65b0   ; 8 cifras
	call 0005ch		;65b3   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e081h		;65b6   ; el record...
	call cifras		;65b9   ; a cifras
	ld hl,0e1f0h		;65bc   ; ...en la fila 1, columna 16
	ld de,00430h		;65bf   ; fila 1, columna 16
	ld bc,00008h		;65c2   ; 8 cifras
	call 0005ch		;65c5   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0660bh		;65c8   ; "PUSH SPACE KEY", fila 14
	ld de,005c8h		;65cb   ; fila 14, columna 8
	ld bc,0000eh		;65ce   ; 14 letras
	call 0005ch		;65d1   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,06619h		;65d4   ; "namcot", fila 17
	ld de,0062bh		;65d7   ; fila 17, columna 11
	ld bc,00008h		;65da   ; 8
	call 0005ch		;65dd   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,06621h		;65e0   ; el (C), fila 20
	ld de,00685h		;65e3   ; fila 20, columna 5
	ld bc,00016h		;65e6   ; 22
	call 0005ch		;65e9   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,06637h		;65ec   ; "ALL RIGHTS RESERVED", fila 22, y vuelve
	ld de,006c6h		;65ef   ; fila 22, columna 6
	ld bc,00013h		;65f2   ; 19
	jp 0005ch		;65f5   ; BIOS LDIRVM - Block transfers to VRAM from memory

; ----------------------------------------------------------------------
; DATOS txt_marcador_titulo: "SCORE" y "HI-SCORE" del titulo con las letras de
;   0x60-0x7F (otro color; 0x7F es el guion)
;   0x65f8..0x660b  (19 bytes)
DATA_txt_marcador_titulo:
	defb 073h,063h,06fh,072h,065h,020h,020h,020h,020h,020h,020h,068h,069h,07fh,073h,063h	; 65f8  score      hi.sc
	defb 06fh,072h,065h	; 6608

; ----------------------------------------------------------------------
; DATOS txt_push_space: "PUSH SPACE KEY" con las letras de 0x20-0x3F (letra -
;   0x20), otro color
;   0x660b..0x6619  (14 bytes)
DATA_txt_push_space:
	defb 030h,035h,033h,028h,020h,033h,030h,021h,023h,025h,020h,02bh,025h,039h	; 660b  053( 30!#% +%9

; ----------------------------------------------------------------------
; DATOS txt_namcot: "namcot": los caracteres 0x10-0x17 del logotipo
;   0x6619..0x6621  (8 bytes)
DATA_txt_namcot:
	defb 010h,011h,012h,013h,014h,015h,016h,017h	; 6619  ........

; ----------------------------------------------------------------------
; DATOS txt_copyright: "(C) 1980 1984 NAMCO LTD.": [ es el (C), ] el punto,
;   las cifras son 0x00-0x09
;   0x6621..0x6637  (22 bytes)
DATA_txt_copyright:
	defb 05bh,020h,001h,009h,008h,000h,020h,001h,009h,008h,004h,020h,04eh,041h,04dh,043h	; 6621  [ .... .... NAMC
	defb 04fh,020h,04ch,054h,044h,05dh	; 6631

; ----------------------------------------------------------------------
; DATOS txt_derechos: "ALL RIGHTS RESERVED"
;   0x6637..0x664a  (19 bytes)
DATA_txt_derechos:
	defb 041h,04ch,04ch,020h,052h,049h,047h,048h,054h,053h,020h,052h,045h,053h,045h,052h	; 6637  ALL RIGHTS RESER
	defb 056h,045h,044h	; 6647

; ----------------------------------------------------------------------
; DATOS logotipo: El logotipo RALLY-X: 7 filas de 32 caracteres (0x80-0xFF,
;   patrones de 0x629A) desde la fila 5
;   0x664a..0x672a  (224 bytes)
DATA_logotipo:
	defb 020h,020h,020h,020h,020h,080h,081h,082h,083h,084h,085h,086h,087h,0a0h,0a1h,084h	; 664a       ...........
	defb 080h,0a2h,0a3h,0a4h,0a5h,0bbh,0bch,0bdh,0beh,0bfh,0c0h,020h,020h,020h,020h,020h	; 665a  ...........     
	defb 020h,020h,020h,020h,020h,088h,089h,084h,08ah,08bh,08ch,08dh,08eh,084h,0a6h,0a7h	; 666a       ...........
	defb 088h,0a8h,0a9h,0aah,0abh,0c1h,0c2h,0c3h,0c4h,0c5h,0c6h,020h,020h,020h,020h,020h	; 667a  ...........     
	defb 020h,020h,020h,020h,020h,088h,08fh,090h,091h,092h,084h,084h,093h,084h,084h,0ach	; 668a       ...........
	defb 088h,084h,0adh,0aeh,084h,0c7h,0c8h,0c9h,0cah,0cbh,0cch,020h,020h,020h,020h,020h	; 669a  ...........     
	defb 020h,020h,020h,020h,020h,088h,094h,084h,095h,096h,084h,084h,097h,084h,084h,0afh	; 66aa       ...........
	defb 088h,084h,0b0h,0b1h,084h,0cdh,084h,0ceh,0cfh,084h,0d0h,020h,020h,020h,020h,020h	; 66ba  ...........     
	defb 020h,020h,020h,020h,020h,098h,099h,084h,09ah,084h,084h,084h,09bh,0b2h,084h,0b3h	; 66ca       ...........
	defb 0b4h,084h,0b5h,0b6h,0b7h,0cdh,084h,0d1h,0d2h,0d3h,0d4h,020h,020h,020h,020h,020h	; 66da  ...........     
	defb 020h,020h,020h,020h,020h,09ch,09dh,09dh,09dh,09dh,09dh,09dh,09dh,09dh,09dh,09dh	; 66ea       ...........
	defb 09dh,09dh,09dh,0b8h,09dh,0cdh,084h,0d5h,09dh,09dh,09dh,020h,020h,020h,020h,020h	; 66fa  ...........     
	defb 020h,020h,020h,020h,020h,084h,09eh,09fh,09fh,09fh,09fh,09fh,09fh,09fh,09fh,09fh	; 670a       ...........
	defb 09fh,09fh,09fh,0b9h,0bah,0d6h,084h,0d7h,09fh,09fh,09fh,020h,020h,020h,020h,020h	; 671a  ...........     

; ======================================================================
; CODIGO 0x672a..0x674c  (34 bytes)
; ======================================================================


marcador_parpadea:		; Cada paso de la partida: "SCORE" en la pagina que se ve, apagado 8 pasos de cada 16 (sale por la cola de 0x6759)
	ld hl,0674ch		;672a   ; "SCORE"
	ld de,00457h		;672d   ; fila 2, columna 23...
	ld a,(0e08eh)		;6730   ; ...de la pagina que se ve
	and a			;6733
	jr z,L_6739		;6734
	ld de,01457h		;6736
L_6739:
	push de			;6739
	ld bc,00005h		;673a
	ld a,(0e087h)		;673d   ; 8 pasos de cada 16...
	and 008h		;6740
	jr z,$+42		;6742   ; ...se escribe (en mitad de 0x6759)...
	ex de,hl			;6744   ; ...y los otros 8, espacios
	ld a,020h		;6745
	call 00056h		;6747   ; BIOS FILVRM - Fills VRAM with value | FILVRM
	jr $+37		;674a   ; sigue en mitad de 0x6759

; ----------------------------------------------------------------------
; DATOS txt_score: "SCORE" y "HI_SCORE" (el _ es el guion)
;   0x674c..0x6759  (13 bytes)
DATA_txt_score:
	defb 053h,043h,04fh,052h,045h,048h,049h,05fh,053h,043h,04fh,052h,045h	; 674c  SCOREHI_SCORE

; ======================================================================
; CODIGO 0x6759..0x6803  (170 bytes)
; ======================================================================


marcador:		; El marcador de la derecha en la pagina que se ve: "HI SCORE" (fila 0), el record (fila 1), "SCORE" (fila 2) y los puntos (fila 3), columna 23
	ld hl,0674ch		;6759   ; "SCORE" en la fila 2, columna 23...
	ld de,00457h		;675c
	ld a,(0e08eh)		;675f   ; ...de la pagina que se ve
	and a			;6762
	jr z,L_6768		;6763
	ld de,01457h		;6765
L_6768:
	push de			;6768
	ld bc,00005h		;6769
L_676C:
	call 0005ch		;676c   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
L_676F:
	pop de			;676f   ; DE
	push de			;6770   ; la fila 2...
	ld hl,0ffc0h		;6771   ; dos filas antes, la 0
	add hl,de			;6774   ; ...- 0x40: fila 0
	ex de,hl			;6775   ; DE
	ld hl,06751h		;6776   ; "HI_SCORE"
	ld bc,00008h		;6779   ; 8 letras
	call 0005ch		;677c   ; BIOS LDIRVM - Block transfers to VRAM from memory
	ld hl,0e0b1h		;677f   ; los puntos
	call cifras		;6782   ; a cifras
	pop de			;6785
	push de			;6786   ; la fila 2...
	ld hl,00020h		;6787   ; en la fila 3
	add hl,de			;678a   ; ...+ 0x20: fila 3
	ex de,hl			;678b   ; DE
	ld hl,0e1f0h		;678c
	ld bc,00008h		;678f   ; 8 cifras
	call 0005ch		;6792   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e081h		;6795   ; el record
	call cifras		;6798   ; a cifras
	pop de			;679b   ; la fila 2
	ld hl,0ffe0h		;679c   ; en la fila 1
	add hl,de			;679f   ; - 0x20: fila 1
	ex de,hl			;67a0   ; DE
	ld hl,0e1f0h		;67a1
	ld bc,00008h		;67a4   ; 8 cifras
	jp 0005ch		;67a7   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM, y vuelve
cifras:		; Los 4 bytes BCD de HL en 8 caracteres en 0xE1F0, a la derecha y sin ceros por delante (al menos "00")
	ld de,0e1f8h		;67aa   ; 8 blancos hacia atras desde 0xE1F8
	ld b,008h		;67ad   ; 8
	ld a,040h		;67af   ; el blanco del marcador
L_67B1:
	dec de			;67b1   ; hacia atras: E1F7...E1F0
	ld (de),a			;67b2
	djnz L_67B1		;67b3   ; los 8
	ld b,003h		;67b5   ; los bytes a cero de delante...
L_67B7:
	ld a,(hl)			;67b7   ; el byte...
	and a			;67b8   ; ...a 0...
	jr nz,L_67C4		;67b9
	inc de			;67bb   ; ...se saltan, dejando sus 2 blancos
	inc de			;67bc
	inc hl			;67bd   ; siguiente
	djnz L_67B7		;67be   ; 3 como mucho
	ld b,001h		;67c0   ; todo a cero: el ultimo byte, "00"
	jr L_67D4		;67c2   ; el primero con algo
L_67C4:
	rra			;67c4   ; la cifra alta...
	rra			;67c5
	rra			;67c6
	rra			;67c7
	and 00fh		;67c8
	jr z,L_67CD		;67ca   ; ...sin cero por delante
	ld (de),a			;67cc   ; sin cero por delante: se escribe
L_67CD:
	inc de			;67cd
	ld a,(hl)			;67ce   ; la baja
	and 00fh		;67cf
	ld (de),a			;67d1   ; la baja, siempre
	inc de			;67d2
	inc hl			;67d3   ; siguiente byte
L_67D4:
	ld a,(hl)			;67d4   ; el resto, las dos cifras
	rra			;67d5   ; los 4 bits altos
	rra			;67d6
	rra			;67d7
	rra			;67d8
	and 00fh		;67d9
	ld (de),a			;67db   ; la cifra
	inc de			;67dc
	ld a,(hl)			;67dd
	and 00fh		;67de   ; los bajos
	ld (de),a			;67e0   ; la cifra
	inc de			;67e1
	inc hl			;67e2   ; siguiente
	djnz L_67D4		;67e3   ; los que quedan
	ret			;67e5
suma_bandera:		; Suma a los puntos (BCD, 0xE0B1-0xE0B4) el valor A de la tabla 0x6803, en centenas; vida extra y record (0x682D)
	push hl			;67e6   ; el valor de la bandera
	ld hl,06803h		;67e7
	add a,l			;67ea   ; + A
	ld l,a			;67eb
	jr nc,L_67EF		;67ec
	inc h			;67ee
L_67EF:
	ld a,(hl)			;67ef
	ld hl,0e0b3h		;67f0   ; BCD: centenas en 0xE0B3...
	ld b,003h		;67f3   ; 3 bytes
	and a			;67f5   ; sin acarreo
L_67F6:
	adc a,(hl)			;67f6   ; ...con el acarreo hacia 0xE0B1
	daa			;67f7   ; BCD
	ld (hl),a			;67f8
	ld a,000h		;67f9   ; solo el acarreo hacia arriba
	dec hl			;67fb   ; el byte de mas arriba
	djnz L_67F6		;67fc
	call vida_extra		;67fe   ; vida extra y record
	pop hl			;6801
	ret			;6802

; ----------------------------------------------------------------------
; DATOS valor_banderas: Lo que vale cada bandera, en centenas BCD: la 1a 1 (o
;   2 doblada), la 2a 2 (4)... la 10a 10 (20)
;   0x6803..0x6817  (20 bytes)
DATA_valor_banderas:
	defb 001h,002h,002h,004h,003h,006h,004h,008h,005h,010h,006h,012h,007h,014h,008h,016h	; 6803  ................
	defb 009h,018h,010h,020h	; 6813

; ======================================================================
; CODIGO 0x6817..0x68ae  (151 bytes)
; ======================================================================


suma_10:		; 10 puntos (la gasolina que sobra al acabar la ronda), vida extra, record y el marcador
	ld a,010h		;6817   ; 10 puntos: 0x10 en 0xE0B4
	ld hl,0e0b4h		;6819
	ld b,004h		;681c   ; 4 bytes
	and a			;681e   ; sin acarreo
L_681F:
	adc a,(hl)			;681f
	daa			;6820   ; BCD
	ld (hl),a			;6821
	ld a,000h		;6822   ; solo el acarreo
	dec hl			;6824   ; hacia arriba
	djnz L_681F		;6825
	call vida_extra		;6827   ; y el marcador
	jp marcador		;682a
vida_extra:		; Una vida mas (0xE0B5, suena 0xE560) al llegar a 20.000 y a 80.000 (0xE0BE cuenta las dadas); y el record 0xE081 si los puntos lo pasan
	ld a,(0e0b2h)		;682d   ; el byte de las decenas de millar
	cp 002h		;6830   ; 20.000...
	jr nz,L_683D		;6832
	ld hl,0e0beh		;6834   ; ...y ninguna dada
	ld a,(hl)			;6837
	and a			;6838
	jr nz,L_6855		;6839
	jr L_6848		;683b
L_683D:
	cp 008h		;683d   ; 80.000...
	jr nz,L_6855		;683f
	ld hl,0e0beh		;6841   ; ...y una dada
	ld a,(hl)			;6844
	dec a			;6845
	jr nz,L_6855		;6846
L_6848:
	inc (hl)			;6848   ; una dada mas
	ld a,001h		;6849   ; el sonido de la vida
	ld (0e560h),a		;684b
	ld hl,0e0b5h		;684e   ; una vida mas
	inc (hl)			;6851
	call vidas		;6852   ; el marcador de vidas
L_6855:
	ld hl,0e081h		;6855   ; el record, byte a byte desde el alto
	ld de,0e0b1h		;6858
	ld b,004h		;685b   ; 4 bytes
L_685D:
	ld a,(de)			;685d   ; los puntos
	cp (hl)			;685e
	ret c			;685f   ; menor: nada
	ld (hl),a			;6860   ; igual: ese byte y el siguiente
	inc hl			;6861   ; el siguiente
	inc de			;6862
	jr nz,L_686C		;6863   ; mayor: el resto se copia
	djnz L_685D		;6865   ; los 4 iguales
	ret			;6867
copia_record:		; Los bytes que faltan de los puntos al record
	ld a,(de)			;6868   ; copia...
	ld (hl),a			;6869
	inc hl			;686a
	inc de			;686b
L_686C:
	djnz copia_record		;686c   ; ...los que quedan
	ret			;686e
vidas:		; Las vidas que quedan como coches pequenos (0xF8-0xFB, 2x2 caracteres) en las filas 21 y 22 de las dos paginas: 8 caracteres de 0x68B6 hacia atras, dos por vida
	ld a,(0e0b5h)		;686f   ; vidas * 2 caracteres antes de 0x68B6
	ld hl,068b6h		;6872
	add a,a			;6875   ; vidas * 2
	jr z,L_6880		;6876   ; ninguna: el principio
	neg		;6878   ; hacia atras
	add a,l			;687a
	ld l,a			;687b
	ld a,0ffh		;687c   ; con acarreo
	adc a,h			;687e
	ld h,a			;687f
L_6880:
	push hl			;6880
	ld de,006b7h		;6881   ; fila 21, columna 23, pagina 0x0400...
	ld bc,00008h		;6884   ; 8 caracteres
	call 0005ch		;6887   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;688a
	push hl			;688b
	ld de,016b7h		;688c   ; ...y 0x1400
	ld bc,00008h		;688f
	call 0005ch		;6892   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	pop hl			;6895
	ld bc,00010h		;6896   ; la fila de abajo: 0x10 mas en la tabla
	add hl,bc			;6899
	push hl			;689a
	ld de,006d7h		;689b   ; fila 22
	ld bc,00008h		;689e
	call 0005ch		;68a1   ; BIOS LDIRVM - Block transfers to VRAM from memory
	pop hl			;68a4
	ld de,016d7h		;68a5
	ld bc,00008h		;68a8   ; 8
	jp 0005ch		;68ab   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM, y vuelve

; ----------------------------------------------------------------------
; DATOS vidas_tabla: Los coches pequenos de las vidas: 4 x (0xF8 0xFA) y 8
;   blancos para la fila de arriba, lo mismo con 0xF9 0xFB para la de abajo
;   0x68ae..0x68ce  (32 bytes)
DATA_vidas_tabla:
	defb 0f8h,0fah,0f8h,0fah,0f8h,0fah,0f8h,0fah,040h,040h,040h,040h,040h,040h,040h,040h	; 68ae  ........@@@@@@@@
	defb 0f9h,0fbh,0f9h,0fbh,0f9h,0fbh,0f9h,0fbh,040h,040h,040h,040h,040h,040h,040h,040h	; 68be  ........@@@@@@@@

; ----------------------------------------------------------------------
; DATOS psg_reposo: Los registros 0-13 del PSG al empezar cada cuadro: todo a
;   0 salvo R7 = 0xB8 (tono en A, B y C, ruido en C)
;   0x68ce..0x68dc  (14 bytes)
DATA_psg_reposo:
	defb 000h,000h,000h,000h,000h,000h,000h,0b8h,000h,000h,000h,000h,000h,000h	; 68ce  ..............

; ======================================================================
; CODIGO 0x68dc..0x69d6  (250 bytes)
; ======================================================================


sonido:		; Cada cuadro: los registros 0-13 del PSG por defecto (0x68CE) en 0xE500; en partida, los efectos los cambian; luego R0-R11 al PSG, y R12-R13 solo si 0xE50C no es 0
	ld hl,068ceh		;68dc   ; el PSG en reposo
	ld de,0e500h		;68df
	ld bc,0000eh		;68e2
	ldir		;68e5
	ld a,(0e080h)		;68e7   ; en partida, los efectos y la musica escriben encima, por orden de prioridad (el ultimo manda)
	and a			;68ea
	jr z,L_6905		;68eb
	call musica_ronda		;68ed   ; la musica de la ronda
	call efecto_elige		;68f0   ; elige efecto
	call salida		;68f3   ; la salida
	call ronda_fin_sonido		;68f6   ; el fin de ronda
	call musica_c		;68f9   ; la melodia de desafio
	call efecto		;68fc   ; el efecto
	call cuenta_sonido		;68ff   ; la cuenta
	call choque_sonido		;6902   ; el choque, que lo pisa todo
L_6905:
	ld hl,0e500h		;6905   ; R0-R11 al PSG
	xor a			;6908
	ld b,00ch		;6909
L_690B:
	ld e,(hl)			;690b
	inc hl			;690c
	call 00093h		;690d   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc a			;6910
	djnz L_690B		;6911
	ld a,(hl)			;6913   ; la envolvente: R12...
	and a			;6914
	ret z			;6915
	ld e,a			;6916
	ld a,00ch		;6917
	call 00093h		;6919   ; BIOS WRTPSG - Writes data to PSG-register | WRTPSG
	inc hl			;691c
	ld e,(hl)			;691d
	inc a			;691e
	jp 00093h		;691f   ; BIOS WRTPSG - Writes data to PSG-register | ...R13, y vuelve

; ----------------------------------------------------------------------
; ===== EL SONIDO =====
; ----------------------------------------------------------------------
musica_c_fin:		; La melodia del canal C se acaba: 0xE565 a 0 y el puntero de vuelta al principio (0x6ED0, envolvente 0x6D5F)
	xor a			;6922
	ld (0e565h),a		;6923
musica_c_rearma:		; Deja preparada la melodia del canal C (0x6ED0) sin sonar
	ld hl,06ed0h		;6926   ; el principio de la melodia
	ld (0e566h),hl		;6929
	inc hl			;692c
	ld a,(hl)			;692d   ; la primera duracion
	ld (0e568h),a		;692e
	ld hl,06d5fh		;6931   ; la envolvente
	ld (0e569h),hl		;6934
	ret			;6937
musica_c:		; La melodia del canal C (0xE565, la de la ronda de desafio, 0x6ED0): pares (nota, cuadros), una envolvente de volumen por cuadro desde 0x6D5F que vuelve a empezar en cada nota; 0xFF acaba
	ld a,(0e565h)		;6938   ; sin melodia: preparada
	and a			;693b
	jr z,musica_c_rearma		;693c
	ld de,(0e566h)		;693e   ; el puntero
	ld a,(de)			;6942   ; la nota
	ld c,a			;6943   ; C: la nota
	inc a			;6944   ; 0xFF: acabada
	jr z,musica_c_fin		;6945
	ld hl,(0e569h)		;6947   ; el volumen de la envolvente...
	ld a,(hl)			;694a
	inc hl			;694b   ; un paso mas
	ld (0e569h),hl		;694c
	ld (0e50ah),a		;694f   ; ...al canal C
	ld hl,0e568h		;6952
	dec (hl)			;6955   ; la duracion
	jr nz,L_6968		;6956   ; aun suena
	inc de			;6958   ; la nota siguiente: su duracion...
	inc de			;6959
	inc de			;695a
	ld a,(de)			;695b
	dec de			;695c   ; ...y la nota
	ld (0e566h),de		;695d   ; guardada
	ld (hl),a			;6961   ; la cuenta
	ld hl,06d5fh		;6962   ; la envolvente vuelve a empezar
	ld (0e569h),hl		;6965   ; la envolvente al principio
L_6968:
	ld b,000h		;6968   ; BC = nota
	ld hl,07093h		;696a   ; el periodo...
	add hl,bc			;696d   ; + nota
	ld e,(hl)			;696e
	inc hl			;696f
	ld d,(hl)			;6970
	ld (0e504h),de		;6971   ; ...al canal C
	ret			;6975
choque_sonido:		; El ruido del choque (0xE562 = 1): calla todos los demas, pone los registros de 0x69D6 (tono grave + ruido) y baja los tres volumenes con la envolvente 0x6D7F hasta su 0xFF
	ld a,(0e562h)		;6976   ; 0xE562: 1 empieza, 2 suena, 0 nada
	dec a			;6979   ; 1: empieza
	jr nz,L_69B2		;697a
	xor a			;697c   ; los demas sonidos, callados
	ld (0e510h),a		;697d
	ld (0e520h),a		;6980
	ld (0e530h),a		;6983   ; la musica del fin
	ld (0e540h),a		;6986   ; la bandera
	ld (0e541h),a		;6989   ; la S
	ld (0e542h),a		;698c   ; el efecto en curso
	ld (0e550h),a		;698f   ; el humo
	ld (0e551h),a		;6992   ; la cuenta
	ld (0e560h),a		;6995   ; la vida extra
	ld (0e561h),a		;6998   ; la alarma
	ld a,002h		;699b   ; sonando
	ld (0e562h),a		;699d
	ld hl,069d6h		;69a0   ; R0-R10 del choque
	ld de,0e500h		;69a3
	ld bc,0000bh		;69a6   ; 11 registros
	ldir		;69a9
	ld hl,06d7fh		;69ab   ; la envolvente
	ld (0e563h),hl		;69ae
	ret			;69b1
L_69B2:
	inc a			;69b2   ; 0: nada
	ret z			;69b3   ; 0xFF: nada
	ld hl,069d6h		;69b4   ; R0-R7 del choque, cada cuadro
	ld de,0e500h		;69b7
	ld bc,00008h		;69ba
	ldir		;69bd
	ld hl,(0e563h)		;69bf   ; el volumen de la envolvente
	ld a,(hl)			;69c2   ; el volumen
	inc hl			;69c3   ; un paso mas
	ld (0e563h),hl		;69c4
	inc a			;69c7   ; 0xFF: acabado (0xE562 a 0)
	jr nz,L_69CD		;69c8
	ld (0e562h),a		;69ca
L_69CD:
	ld hl,0e508h		;69cd   ; a los tres canales
	ld (hl),a			;69d0   ; R8...
	inc hl			;69d1
	ld (hl),a			;69d2   ; ...R9...
	inc hl			;69d3
	ld (hl),a			;69d4   ; ...y R10
	ret			;69d5

; ----------------------------------------------------------------------
; DATOS psg_choque: R0-R10 del choque: periodos 0xFFF, 0x5F2 y 0xFFF, ruido
;   0x1F, R7 = 0x82, volumen 15 en los tres
;   0x69d6..0x69e1  (11 bytes)
DATA_psg_choque:
	defb 0ffh,00fh,0f2h,005h,0ffh,00fh,01fh,082h,00fh,00fh,00fh	; 69d6  ...........

; ======================================================================
; CODIGO 0x69e1..0x6cff  (798 bytes)
; ======================================================================


cuenta_rearma:		; Deja preparada la escala de la cuenta de la gasolina (0x6EBF)
	ld de,06ebfh		;69e1   ; la escala, al principio
	ld hl,0e552h		;69e4
	ld (hl),e			;69e7
	inc hl			;69e8
	ld (hl),d			;69e9
	inc hl			;69ea
	inc de			;69eb   ; la primera duracion
	ld a,(de)			;69ec
	ld (hl),a			;69ed
	ret			;69ee
cuenta_sonido:		; Mientras se cuenta la gasolina que sobra (0xE551): la escala de 0x6EBF en el canal B, volumen 12
	ld hl,0e551h		;69ef   ; sin cuenta: preparada
	ld a,(hl)			;69f2   ; 0xE551
	and a			;69f3
	jr z,cuenta_rearma		;69f4   ; nada: la escala preparada
	inc hl			;69f6   ; el puntero
	ld e,(hl)			;69f7
	inc hl			;69f8
	ld d,(hl)			;69f9
	inc hl			;69fa   ; HL: la cuenta
	ld a,(de)			;69fb   ; la nota
	ld c,a			;69fc   ; C: la nota
	inc a			;69fd   ; 0xFF: preparada otra vez
	jr z,cuenta_rearma		;69fe
	dec (hl)			;6a00   ; la duracion
	jr nz,L_6A0D		;6a01
	inc de			;6a03   ; la siguiente
	inc de			;6a04
	inc de			;6a05
	ld a,(de)			;6a06   ; la duracion de la siguiente
	ld (hl),a			;6a07
	dec de			;6a08
	dec hl			;6a09   ; guardada
	ld (hl),d			;6a0a
	dec hl			;6a0b
	ld (hl),e			;6a0c
L_6A0D:
	ld hl,07093h		;6a0d   ; el periodo...
	ld b,000h		;6a10
	add hl,bc			;6a12   ; + nota
	ld e,(hl)			;6a13   ; DE: el periodo
	inc hl			;6a14   ; alta
	ld d,(hl)			;6a15
	ld (0e502h),de		;6a16   ; ...al canal B
	ld a,00ch		;6a1a   ; volumen 12
	ld (0e509h),a		;6a1c
	ret			;6a1f
efecto_fin:		; Sin efecto, cada cuadro: la envolvente a 0x6D4F, y luego un 0 que debia ir a 0xE542 cae en el byte bajo de 0xE547: el puntero queda en 0x6D00 y el primer cuadro de cada efecto toma su volumen de alli (11, de env_b) en vez de 12; 0xE542 sigue a 1 tras acabar, sin otra consecuencia (al llegar al 0xFF vuelve aqui)
	ld hl,06d4fh		;6a20   ; la envolvente al principio
	ld (0e547h),hl		;6a23
	xor a			;6a26   ; quiere borrar 0xE542 (efecto acabado), pero escribe en 0xE547: el puntero queda en 0x6D00
	ld (0e547h),a		;6a27
	ret			;6a2a
efecto:		; El efecto del canal C (0xE542): una lista de notas (0xE543), cada una 0xE546 cuadros, hasta el 0xFF; el volumen de 0x6D4F, que vuelve a empezar en cada nota
	ld a,(0e542h)		;6a2b   ; sin efecto
	and a			;6a2e
	jr z,efecto_fin		;6a2f
	ld de,(0e543h)		;6a31   ; la nota
	ld a,(de)			;6a35   ; la nota
	cp 0ffh		;6a36   ; 0xFF: acabado
	jr z,efecto_fin		;6a38
	ld hl,0e545h		;6a3a
	dec (hl)			;6a3d   ; los cuadros de la nota
	jr nz,L_6A4F		;6a3e
	inc hl			;6a40   ; acabada: la cuenta de nuevo...
	ld c,(hl)			;6a41   ; la recarga...
	dec hl			;6a42
	ld (hl),c			;6a43   ; ...a la cuenta
	dec hl			;6a44
	inc de			;6a45   ; ...la nota siguiente...
	ld (hl),d			;6a46   ; el puntero de la nota, guardado
	dec hl			;6a47
	ld (hl),e			;6a48
	ld hl,06d4fh		;6a49   ; ...y la envolvente al principio
	ld (0e547h),hl		;6a4c
L_6A4F:
	ld hl,07093h		;6a4f   ; el periodo...
	add a,l			;6a52   ; + nota
	ld l,a			;6a53
	ld a,000h		;6a54
	adc a,h			;6a56
	ld h,a			;6a57
	ld e,(hl)			;6a58   ; el periodo
	inc hl			;6a59
	ld d,(hl)			;6a5a
	ld (0e504h),de		;6a5b   ; ...al canal C
	ld hl,(0e547h)		;6a5f   ; el volumen de la envolvente
	ld a,(hl)			;6a62   ; el volumen
	inc hl			;6a63   ; un paso mas
	ld (0e547h),hl		;6a64
	ld (0e50ah),a		;6a67   ; al canal C
	ld hl,00000h		;6a6a   ; los canales A y B callados
	ld (0e508h),hl		;6a6d   ; R8 y R9 a 0
	ret			;6a70
efecto_elige:		; Arranca el efecto pedido, el primero de: bandera 0xE540 (0x6E87), bandera que dobla 0xE541 (0x6E79), vida extra 0xE560 (0x6E9B, notas de 4 cuadros), humo 0xE550 (0x6E8F) y la alarma de la gasolina 0xE561 = 1 (0x6E94, notas de 15 cuadros; queda en 2 y no se repite)
	ld a,(0e540h)		;6a71   ; la bandera
	and a			;6a74
	jr z,L_6A8E		;6a75
	xor a			;6a77   ; atendido
	ld (0e540h),a		;6a78
	ld de,06e87h		;6a7b   ; la lista de la bandera
efecto_pon:		; El efecto DE, notas de 2 cuadros
	ld hl,0e542h		;6a7e   ; el efecto: en marcha...
	ld (hl),001h		;6a81   ; en marcha
	inc hl			;6a83   ; ...su lista...
	ld (hl),e			;6a84   ; la lista
	inc hl			;6a85
	ld (hl),d			;6a86
	inc hl			;6a87   ; ...y 2 cuadros por nota
	ld (hl),002h		;6a88
	inc hl			;6a8a
	ld (hl),002h		;6a8b   ; la recarga
	ret			;6a8d
L_6A8E:
	ld a,(0e541h)		;6a8e   ; la S
	and a			;6a91
	jr z,L_6A9E		;6a92
	xor a			;6a94   ; atendido
	ld (0e541h),a		;6a95
	ld de,06e79h		;6a98   ; la lista de la S
	jp efecto_pon		;6a9b
L_6A9E:
	ld a,(0e560h)		;6a9e   ; la vida extra
	and a			;6aa1
	jr z,L_6ABB		;6aa2
	xor a			;6aa4   ; atendido
	ld (0e560h),a		;6aa5
	ld de,06e9bh		;6aa8   ; la lista
	ld hl,0e542h		;6aab
	ld (hl),001h		;6aae   ; en marcha
	inc hl			;6ab0
	ld (hl),e			;6ab1   ; la lista: baja...
	inc hl			;6ab2
	ld (hl),d			;6ab3   ; ...y alta
	inc hl			;6ab4
	ld (hl),004h		;6ab5   ; 4 cuadros por nota
	inc hl			;6ab7   ; la recarga
	ld (hl),004h		;6ab8
	ret			;6aba
L_6ABB:
	ld a,(0e550h)		;6abb   ; el humo
	and a			;6abe   ; pedido
	jr z,L_6AD8		;6abf
	xor a			;6ac1
	ld (0e550h),a		;6ac2   ; atendido
	ld de,06e8fh		;6ac5   ; la lista del humo
	ld hl,0e542h		;6ac8   ; el efecto...
	ld (hl),001h		;6acb   ; ...en marcha
	inc hl			;6acd   ; su lista
	ld (hl),e			;6ace
	inc hl			;6acf
	ld (hl),d			;6ad0
	inc hl			;6ad1
	ld (hl),002h		;6ad2   ; 2 cuadros
	inc hl			;6ad4   ; la recarga
	ld (hl),002h		;6ad5   ; 2
	ret			;6ad7
L_6AD8:
	ld a,(0e561h)		;6ad8   ; la alarma, solo una vez
	dec a			;6adb
	ret nz			;6adc
	ld a,002h		;6add   ; ya sonada
	ld (0e561h),a		;6adf
	ld hl,06e94h		;6ae2   ; la lista de la alarma
	ld (0e543h),hl		;6ae5
	ld hl,00f0fh		;6ae8   ; 15 cuadros por nota
	ld (0e545h),hl		;6aeb   ; la cuenta y la recarga
	ld a,001h		;6aee
	ld (0e542h),a		;6af0   ; en marcha
	ret			;6af3
salida:		; La musica de la salida (0xE520), a tres canales: 0x706E en A (manda su 0xFF), 0x704E en B y 0x701C en C, volumen 12; al acabar, 0xE520 a 0
	ld hl,0e520h		;6af4   ; la salida
	ld a,(hl)			;6af7
	and a			;6af8
	jr z,salida_rearma		;6af9
	call tres_canales		;6afb   ; un cuadro
	and a			;6afe   ; aun suena
	ret nz			;6aff
salida_rearma:		; Los tres punteros de la salida al principio
	ld hl,0e520h		;6b00   ; acabada: preparada otra vez
	xor a			;6b03   ; 0xE520: parada
	ld (hl),a			;6b04
	inc hl			;6b05
	ld de,0706eh		;6b06   ; canal A: 0x706E...
	ld (hl),e			;6b09
	inc hl			;6b0a
	ld (hl),d			;6b0b
	inc hl			;6b0c
	inc de			;6b0d   ; ...con su primera duracion
	ld a,(de)			;6b0e
	ld (hl),a			;6b0f
	inc hl			;6b10
	ld de,0704eh		;6b11   ; canal B: 0x704E
	ld (hl),e			;6b14
	inc hl			;6b15
	ld (hl),d			;6b16
	inc hl			;6b17
	inc de			;6b18   ; su duracion
	ld a,(de)			;6b19
	ld (hl),a			;6b1a
	inc hl			;6b1b
	ld de,0701ch		;6b1c   ; canal C: 0x701C
	ld (hl),e			;6b1f
	inc hl			;6b20
	ld (hl),d			;6b21
	inc hl			;6b22
	inc de			;6b23   ; su duracion
	ld a,(de)			;6b24
	ld (hl),a			;6b25
	inc hl			;6b26
	ret			;6b27
ronda_fin_sonido:		; La musica del fin de ronda (0xE530), a tres canales: 0x6EAC en A, 0x6EAA en B y 0x6EA8 en C: la misma melodia en eco, 8 y 16 cuadros tarde
	ld hl,0e530h		;6b28   ; el fin de ronda
	ld a,(hl)			;6b2b
	and a			;6b2c
	jr z,ronda_fin_rearma		;6b2d
	call tres_canales		;6b2f   ; un cuadro
	and a			;6b32   ; aun suena
	ret nz			;6b33
ronda_fin_rearma:		; Los tres punteros del fin de ronda al principio
	ld hl,0e530h		;6b34   ; 0xE530: parada
	xor a			;6b37
	ld (hl),a			;6b38
	inc hl			;6b39   ; canal A: 0x6EAC...
	ld de,06each		;6b3a
	ld (hl),e			;6b3d
	inc hl			;6b3e
	ld (hl),d			;6b3f
	inc hl			;6b40
	inc de			;6b41   ; ...con su primera duracion
	ld a,(de)			;6b42
	ld (hl),a			;6b43
	inc hl			;6b44
	ld de,06eaah		;6b45   ; canal B: 0x6EAA
	ld (hl),e			;6b48
	inc hl			;6b49
	ld (hl),d			;6b4a
	inc hl			;6b4b
	inc de			;6b4c   ; su duracion
	ld a,(de)			;6b4d
	ld (hl),a			;6b4e
	inc hl			;6b4f
	ld de,06ea8h		;6b50   ; canal C: 0x6EA8
	ld (hl),e			;6b53
	inc hl			;6b54
	ld (hl),d			;6b55
	inc hl			;6b56
	inc de			;6b57   ; su duracion
	ld a,(de)			;6b58
	ld (hl),a			;6b59
	inc hl			;6b5a
	ret			;6b5b
tres_canales:		; Un cuadro de una musica a tres canales (HL: estado y tres pares puntero/cuenta): cada canal pasa de nota al acabar su cuenta, periodo de 0x7093 y volumen 12; devuelve A = 0 cuando el canal A llega al 0xFF
	inc hl			;6b5c   ; el canal A: la nota
	ld e,(hl)			;6b5d   ; el puntero de la nota del canal A
	inc hl			;6b5e
	ld d,(hl)			;6b5f
	inc hl			;6b60   ; HL: su cuenta
	dec (hl)			;6b61   ; la duracion
	jr nz,L_6B70		;6b62
	inc de			;6b64   ; acabada: la siguiente
	inc de			;6b65
	inc de			;6b66
	ld a,(de)			;6b67   ; la duracion de la siguiente
	dec de			;6b68
	ld (hl),a			;6b69
	dec hl			;6b6a   ; DE: la nota siguiente, guardada
	ld (hl),d			;6b6b
	dec hl			;6b6c
	ld (hl),e			;6b6d
	inc hl			;6b6e
	inc hl			;6b6f
L_6B70:
	ld a,(de)			;6b70   ; 0xFF: acabada
	inc a			;6b71   ; 0xFF...
	ret z			;6b72   ; ...devuelve A = 0
	dec a			;6b73   ; el periodo...
	ld de,07093h		;6b74
	add a,e			;6b77   ; DE = 0x7093 + nota
	ld e,a			;6b78
	ld a,000h		;6b79
	adc a,d			;6b7b
	ld d,a			;6b7c
	ld a,(de)			;6b7d   ; el periodo
	ld c,a			;6b7e
	inc de			;6b7f
	ld a,(de)			;6b80
	ld b,a			;6b81
	ld (0e500h),bc		;6b82   ; ...al canal A
	ld a,00ch		;6b86   ; volumen 12
	ld (0e508h),a		;6b88
	inc hl			;6b8b   ; el canal B
	ld e,(hl)			;6b8c   ; el puntero del canal B
	inc hl			;6b8d
	ld d,(hl)			;6b8e
	inc hl			;6b8f
	dec (hl)			;6b90   ; su cuenta
	jr nz,L_6B9F		;6b91
	inc de			;6b93   ; la siguiente
	inc de			;6b94
	inc de			;6b95
	ld a,(de)			;6b96
	dec de			;6b97
	ld (hl),a			;6b98
	dec hl			;6b99
	ld (hl),d			;6b9a
	dec hl			;6b9b
	ld (hl),e			;6b9c
	inc hl			;6b9d
	inc hl			;6b9e
L_6B9F:
	ld a,(de)			;6b9f   ; la nota (el 0xFF de B no se mira)
	ld de,07093h		;6ba0
	add a,e			;6ba3   ; DE = 0x7093 + nota
	ld e,a			;6ba4
	ld a,000h		;6ba5
	adc a,d			;6ba7
	ld d,a			;6ba8
	ld a,(de)			;6ba9   ; el periodo
	ld c,a			;6baa
	inc de			;6bab
	ld a,(de)			;6bac
	ld b,a			;6bad
	ld (0e502h),bc		;6bae   ; ...al canal B
	ld a,00ch		;6bb2
	ld (0e509h),a		;6bb4
	inc hl			;6bb7   ; el canal C
	ld e,(hl)			;6bb8   ; el puntero del canal C
	inc hl			;6bb9
	ld d,(hl)			;6bba
	inc hl			;6bbb
	dec (hl)			;6bbc   ; su cuenta
	jr nz,L_6BCB		;6bbd
	inc de			;6bbf   ; la siguiente
	inc de			;6bc0
	inc de			;6bc1
	ld a,(de)			;6bc2
	dec de			;6bc3
	ld (hl),a			;6bc4
	dec hl			;6bc5
	ld (hl),d			;6bc6
	dec hl			;6bc7
	ld (hl),e			;6bc8
	inc hl			;6bc9
	inc hl			;6bca
L_6BCB:
	ld a,(de)			;6bcb   ; la nota
	ld de,07093h		;6bcc
	add a,e			;6bcf   ; DE = 0x7093 + nota
	ld e,a			;6bd0
	ld a,000h		;6bd1
	adc a,d			;6bd3
	ld d,a			;6bd4
	ld a,(de)			;6bd5   ; el periodo
	ld c,a			;6bd6
	inc de			;6bd7
	ld a,(de)			;6bd8
	ld b,a			;6bd9
	ld (0e504h),bc		;6bda   ; ...al canal C
	ld a,00ch		;6bde
	ld (0e50ah),a		;6be0
	ret			;6be3
musica_vuelta:		; La musica de la ronda llega al 0xFF del canal A: 0xE511 cuenta las vueltas; en la 1 y la 2, el estribillo (0x6DCF en A, 0x6E10 en B); en la 3, otra vez la de entrada (0x6C20)
	ld hl,0e510h		;6be4   ; una vuelta mas
	inc hl			;6be7   ; 0xE511
	inc (hl)			;6be8
	ld a,(hl)			;6be9
	cp 003h		;6bea   ; la tercera: la de entrada
	jr z,L_6C19		;6bec
	ld de,06dcfh		;6bee   ; el estribillo: canal A...
	inc hl			;6bf1   ; 0xE512: canal A
	ld (hl),e			;6bf2
	inc hl			;6bf3
	ld (hl),d			;6bf4
	inc de			;6bf5
	ld a,(de)			;6bf6   ; la duracion
	inc hl			;6bf7   ; en 0xE514
	ld (hl),a			;6bf8
	ld de,06d3fh		;6bf9   ; ...su envolvente...
	inc hl			;6bfc   ; 0xE515: envolvente A
	ld (hl),e			;6bfd
	inc hl			;6bfe
	ld (hl),d			;6bff
	inc hl			;6c00
	ld de,06e10h		;6c01   ; ...canal B...
	ld (hl),e			;6c04   ; 0xE517: canal B
	inc hl			;6c05
	ld (hl),d			;6c06
	inc hl			;6c07
	inc de			;6c08
	ld a,(de)			;6c09   ; la duracion
	ld (hl),a			;6c0a   ; en 0xE519
	ld de,06cffh		;6c0b   ; ...y su envolvente
	inc hl			;6c0e   ; 0xE51A: envolvente B
	ld (hl),e			;6c0f
	inc hl			;6c10
	ld (hl),d			;6c11
	inc de			;6c12
	inc hl			;6c13
	ld a,(de)			;6c14
	ld (hl),a			;6c15
	jp musica_ronda		;6c16   ; y suena ya
L_6C19:
	call musica_entrada		;6c19   ; la de entrada...
	jp musica_ronda		;6c1c   ; ...y suena ya
musica_rearma:		; Sin musica de ronda (0xE510 a 0): la cuenta 0xE511 a 0 y preparada la de entrada
	inc hl			;6c1f
musica_entrada:		; La musica de entrada de la ronda: en las normales 0x6F05 (A) y 0x6F8A (B); en las de desafio 0x6DCF (A) y 0x6E40 (B); envolventes 0x6D3F (A) y 0x6CFF (B)
	xor a			;6c20
	ld (hl),a			;6c21   ; 0xE511 a 0
	ld a,(0e0b0h)		;6c22   ; desafio
	cpl			;6c25
	and 003h		;6c26
	jp z,L_6C50		;6c28
	ld de,06f05h		;6c2b   ; entrada normal: canal A
	inc hl			;6c2e   ; 0xE512
	ld (hl),e			;6c2f
	inc hl			;6c30
	ld (hl),d			;6c31
	inc de			;6c32
	ld a,(de)			;6c33   ; la duracion...
	inc hl			;6c34
	ld (hl),a			;6c35   ; ...en 0xE514
	ld de,06d3fh		;6c36
	inc hl			;6c39   ; 0xE515
	ld (hl),e			;6c3a
	inc hl			;6c3b
	ld (hl),d			;6c3c
	inc hl			;6c3d
	ld de,06f8ah		;6c3e   ; canal B
	ld (hl),e			;6c41   ; 0xE517
	inc hl			;6c42
	ld (hl),d			;6c43
	inc hl			;6c44
	inc de			;6c45
	ld a,(de)			;6c46   ; la duracion...
	ld (hl),a			;6c47   ; ...en 0xE519
	ld de,06cffh		;6c48
	inc hl			;6c4b
	ld (hl),e			;6c4c   ; 0xE51A
	inc hl			;6c4d
	ld (hl),d			;6c4e
	ret			;6c4f
L_6C50:
	ld de,06dcfh		;6c50   ; entrada de desafio: canal A (el del estribillo)
	inc hl			;6c53
	ld (hl),e			;6c54   ; 0xE512
	inc hl			;6c55
	ld (hl),d			;6c56
	inc de			;6c57
	ld a,(de)			;6c58   ; la duracion...
	inc hl			;6c59
	ld (hl),a			;6c5a   ; ...en 0xE514
	ld de,06d3fh		;6c5b
	inc hl			;6c5e
	ld (hl),e			;6c5f   ; 0xE515
	inc hl			;6c60
	ld (hl),d			;6c61
	inc hl			;6c62
	ld de,06e40h		;6c63   ; canal B
	ld (hl),e			;6c66   ; 0xE517
	inc hl			;6c67
	ld (hl),d			;6c68
	inc hl			;6c69
	inc de			;6c6a
	ld a,(de)			;6c6b   ; la duracion...
	ld (hl),a			;6c6c   ; ...en 0xE519
	ld de,06cffh		;6c6d
	inc hl			;6c70
	ld (hl),e			;6c71   ; 0xE51A
	inc hl			;6c72
	ld (hl),d			;6c73
	ret			;6c74
musica_ronda:		; Un cuadro de la musica de la ronda (0xE510): canal A con su envolvente 0x6D3F y canal B con la 0x6CFF, las dos de vuelta al principio en cada nota
	ld hl,0e510h		;6c75   ; sin musica: preparada
	ld a,(hl)			;6c78
	and a			;6c79
	jp z,musica_rearma		;6c7a
	inc hl			;6c7d
	inc hl			;6c7e
	ld e,(hl)			;6c7f   ; la nota del canal A
	inc hl			;6c80
	ld d,(hl)			;6c81
	inc hl			;6c82   ; HL: la cuenta de la nota
	ld a,(hl)			;6c83   ; la cuenta, antes de bajar
	dec (hl)			;6c84   ; la duracion
	jr nz,L_6C9C		;6c85
	inc de			;6c87   ; acabada: la siguiente...
	inc de			;6c88
	inc de			;6c89
	ld a,(de)			;6c8a   ; la duracion de la siguiente...
	ld (hl),a			;6c8b   ; ...a la cuenta
	dec de			;6c8c   ; DE: la nota siguiente
	dec hl			;6c8d   ; guardada en 0xE512...
	ld (hl),d			;6c8e
	dec hl			;6c8f   ; ...y 0xE513
	ld (hl),e			;6c90
	inc hl			;6c91
	inc hl			;6c92
	ld de,06d3fh		;6c93   ; ...y la envolvente al principio
	inc hl			;6c96   ; la envolvente A en 0xE515...
	ld (hl),e			;6c97
	inc hl			;6c98   ; ...y 0xE516
	ld (hl),d			;6c99
	dec hl			;6c9a   ; HL de vuelta a la cuenta
	dec hl			;6c9b
L_6C9C:
	ld a,(de)			;6c9c   ; 0xFF: la vuelta
	cp 0ffh		;6c9d
	jp z,musica_vuelta		;6c9f
	ld de,07093h		;6ca2   ; el periodo...
	add a,e			;6ca5   ; DE = 0x7093 + nota
	ld e,a			;6ca6
	ld a,000h		;6ca7
	adc a,d			;6ca9
	ld d,a			;6caa
	ld a,(de)			;6cab   ; el periodo: byte bajo...
	ld c,a			;6cac
	inc de			;6cad
	ld a,(de)			;6cae   ; ...y alto
	ld b,a			;6caf
	ld (0e500h),bc		;6cb0   ; ...al canal A
	inc hl			;6cb4   ; el volumen de la envolvente
	ld e,(hl)			;6cb5   ; el puntero de la envolvente
	inc hl			;6cb6
	ld d,(hl)			;6cb7
	ld a,(de)			;6cb8   ; el volumen
	inc de			;6cb9   ; un paso mas...
	ld (hl),d			;6cba   ; ...guardado
	dec hl			;6cbb
	ld (hl),e			;6cbc
	ld (0e508h),a		;6cbd   ; al canal A
	inc hl			;6cc0
	inc hl			;6cc1
	ld e,(hl)			;6cc2   ; la nota del canal B
	inc hl			;6cc3
	ld d,(hl)			;6cc4   ; HL: la cuenta del canal B
	inc hl			;6cc5
	ld a,(hl)			;6cc6
	dec (hl)			;6cc7   ; baja
	jr nz,L_6CDF		;6cc8
	inc de			;6cca   ; la siguiente: su duracion...
	inc de			;6ccb
	inc de			;6ccc
	ld a,(de)			;6ccd
	ld (hl),a			;6cce
	dec de			;6ccf   ; ...y la nota
	dec hl			;6cd0   ; guardada
	ld (hl),d			;6cd1
	dec hl			;6cd2
	ld (hl),e			;6cd3
	inc hl			;6cd4
	inc hl			;6cd5
	ld de,06cffh		;6cd6   ; envolvente B al principio
	inc hl			;6cd9
	ld (hl),e			;6cda
	inc hl			;6cdb
	ld (hl),d			;6cdc
	dec hl			;6cdd
	dec hl			;6cde
L_6CDF:
	ld a,(de)			;6cdf   ; el periodo...
	ld de,07093h		;6ce0
	add a,e			;6ce3   ; DE = 0x7093 + nota
	ld e,a			;6ce4
	ld a,000h		;6ce5
	adc a,d			;6ce7
	ld d,a			;6ce8
	ld a,(de)			;6ce9   ; el periodo
	ld c,a			;6cea
	inc de			;6ceb
	ld a,(de)			;6cec
	ld b,a			;6ced
	ld (0e502h),bc		;6cee   ; ...al canal B
	inc hl			;6cf2   ; el volumen de la envolvente
	ld e,(hl)			;6cf3
	inc hl			;6cf4
	ld d,(hl)			;6cf5   ; el puntero de la envolvente B
	ld a,(de)			;6cf6   ; el volumen
	inc de			;6cf7
	ld (hl),d			;6cf8   ; un paso mas, guardado
	dec hl			;6cf9
	ld (hl),e			;6cfa
	ld (0e509h),a		;6cfb   ; al canal B
	ret			;6cfe

; ----------------------------------------------------------------------
; DATOS env_b: La envolvente del canal B de la musica: 64 volumenes, de 11 a 0
;   0x6cff..0x6d3f  (64 bytes)
DATA_env_b:
	defb 00bh,00bh,00bh,00bh,00bh,00bh,00ah,00ah,009h,009h,008h,008h,007h,007h,007h,007h	; 6cff  ................
	defb 007h,007h,007h,007h,006h,006h,005h,005h,005h,004h,004h,004h,004h,003h,003h,003h	; 6d0f  ................
	defb 003h,003h,002h,002h,002h,002h,002h,002h,001h,001h,001h,001h,001h,001h,001h,001h	; 6d1f  ................
	defb 001h,001h,001h,001h,001h,001h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d2f  ................

; ----------------------------------------------------------------------
; DATOS env_a: La envolvente del canal A de la musica: 10, 10, 9, 9, 7, 7, 5,
;   5 y silencio (notas cortas)
;   0x6d3f..0x6d4f  (16 bytes)
DATA_env_a:
	defb 00ah,00ah,009h,009h,007h,007h,005h,005h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d3f  ................

; ----------------------------------------------------------------------
; DATOS env_efecto: La envolvente de los efectos: 12 cuadros a 12 y silencio
;   0x6d4f..0x6d5f  (16 bytes)
DATA_env_efecto:
	defb 00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch,00ch,000h,000h,000h,000h	; 6d4f  ................

; ----------------------------------------------------------------------
; DATOS env_c: La envolvente de la melodia del canal C: de 15 a 0
;   0x6d5f..0x6d7f  (32 bytes)
DATA_env_c:
	defb 00fh,00dh,00bh,00ah,00ah,00ah,00ah,00ah,00ah,009h,008h,007h,006h,005h,004h,003h	; 6d5f  ................
	defb 002h,001h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h,000h	; 6d6f  ................

; ----------------------------------------------------------------------
; DATOS env_choque: La envolvente del choque: de 14 a 2, y 0xFF
;   0x6d7f..0x6dcf  (80 bytes)
DATA_env_choque:
	defb 008h,00eh,00dh,00ch,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh,00bh	; 6d7f  ................
	defb 00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah,00ah,009h,009h,009h,009h,009h,009h	; 6d8f  ................
	defb 009h,009h,009h,009h,008h,008h,008h,008h,008h,008h,008h,008h,008h,008h,007h,007h	; 6d9f  ................
	defb 007h,007h,007h,007h,007h,007h,007h,007h,006h,006h,006h,006h,006h,006h,006h,006h	; 6daf  ................
	defb 006h,006h,005h,005h,005h,005h,005h,005h,005h,005h,005h,005h,004h,003h,002h,0ffh	; 6dbf  ................

; ----------------------------------------------------------------------
; DATOS m_estribillo_a: Canal A del estribillo y de la entrada de desafio:
;   pares (nota, cuadros), 385 cuadros, 0xFF. La nota es el desplazamiento en
;   la tabla de periodos 0x7093 (0 = silencio)
;   0x6dcf..0x6e10  (65 bytes)
DATA_m_estribillo_a:
	defb 020h,00dh,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6dcf   . .8.8. . .8.8.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6ddf   . .8.8. . .8.8.
	defb 012h,00ch,012h,00ch,02ah,00ch,02ah,00ch,012h,00ch,012h,00ch,02ah,00ch,02ah,00ch	; 6def  ....*.*.....*.*.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6dff   . .8.8. . .8.8.
	defb 0ffh	; 6e0f

; ----------------------------------------------------------------------
; DATOS m_estribillo_b: Canal B del estribillo: 385 cuadros, lo mismo que el
;   A, asi que el A lo corta justo al acabar (sigue en 0x6E40 sin 0xFF)
;   0x6e10..0x6e40  (48 bytes)
DATA_m_estribillo_b:
	defb 05eh,019h,058h,00ch,05eh,00ch,062h,00ch,058h,00ch,05eh,00ch,062h,00ch,058h,00ch	; 6e10  ^.X.^.b.X.^.b.X.
	defb 054h,00ch,050h,00ch,04ah,00ch,050h,030h,04ah,00ch,050h,00ch,054h,00ch,050h,00ch	; 6e20  T.P.J.P0J.P.T.P.
	defb 058h,00ch,054h,00ch,050h,00ch,054h,00ch,058h,00ch,050h,018h,04ah,00ch,046h,030h	; 6e30  X.T.P.T.X.P.J.F0

; ----------------------------------------------------------------------
; DATOS m_desafio_b: Canal B de la entrada de desafio: 389 cuadros; el A (385)
;   la corta en la ultima nota. Sin 0xFF: lo que sigue son los efectos, que
;   nunca llega a leer
;   0x6e40..0x6e79  (57 bytes)
DATA_m_desafio_b:
	defb 050h,00dh,04ch,00ch,046h,00ch,050h,00ch,04eh,00ch,046h,00ch,042h,00ch,046h,00ch	; 6e40  P.L.F.P.N.F.B.F.
	defb 042h,00ch,03eh,00ch,038h,00ch,042h,00ch,040h,00ch,038h,024h,042h,00ch,03eh,00ch	; 6e50  B.>.8.B.@.8$B.>.
	defb 038h,00ch,034h,00ch,038h,00ch,03eh,00ch,042h,00ch,044h,00ch,046h,00ch,04eh,00ch	; 6e60  8.4.8.>.B.D.F.N.
	defb 046h,00ch,042h,00ch,040h,030h,004h,004h,00eh	; 6e70  F.B.@0...

; ----------------------------------------------------------------------
; DATOS e_dobla: Efecto de la bandera que dobla: dos escaladas de 7 notas (sin
;   0xFF: sigue con la de 0x6E87)
;   0x6e79..0x6e87  (14 bytes)
DATA_e_dobla:
	defb 05ah,060h,064h,068h,06eh,072h,078h,05ah,060h,064h,068h,06eh,072h,078h	; 6e79  Z`dhnrxZ`dhnrx

; ----------------------------------------------------------------------
; DATOS e_bandera: Efecto de la bandera: 7 notas subiendo, 0xFF
;   0x6e87..0x6e8f  (8 bytes)
DATA_e_bandera:
	defb 060h,064h,068h,06eh,072h,078h,07ch,0ffh	; 6e87  `dhnrx|.

; ----------------------------------------------------------------------
; DATOS e_humo: Efecto del humo: 4 notas graves, 0xFF
;   0x6e8f..0x6e94  (5 bytes)
DATA_e_humo:
	defb 026h,028h,02ah,02ch,0ffh	; 6e8f

; ----------------------------------------------------------------------
; DATOS e_alarma: La alarma de la gasolina: 6 veces la misma nota, 0xFF
;   0x6e94..0x6e9b  (7 bytes)
DATA_e_alarma:
	defb 044h,044h,044h,044h,044h,044h,0ffh	; 6e94

; ----------------------------------------------------------------------
; DATOS e_vida: Efecto de la vida extra: dos notas alternadas 6 veces, 0xFF
;   0x6e9b..0x6ea8  (13 bytes)
DATA_e_vida:
	defb 072h,076h,072h,076h,072h,076h,072h,076h,072h,076h,072h,076h,0ffh	; 6e9b  rvrvrvrvrvrv.

; ----------------------------------------------------------------------
; DATOS m_fin_bc: Canales C (0x6EA8) y B (0x6EAA) del fin de ronda: un
;   silencio de 8 cuadros cada uno, y siguen leyendo: B toca la melodia de
;   0x6EAC 8 cuadros tarde y C 16, un eco a tres voces que acaba con el 0xFF
;   del A
;   0x6ea8..0x6eac  (4 bytes)
DATA_m_fin_bc:
	defb 000h,008h,000h,008h	; 6ea8

; ----------------------------------------------------------------------
; DATOS m_fin_a: Canal A del fin de ronda: 109 cuadros, 0xFF
;   0x6eac..0x6ebf  (19 bytes)
DATA_m_fin_a:
	defb 000h,009h,056h,00ch,05eh,00ch,064h,00ch,05ah,00ch,060h,00ch,05eh,00ch,06eh,00ch	; 6eac  ..V.^.d.Z.`.^.n.
	defb 000h,010h,0ffh	; 6ebc

; ----------------------------------------------------------------------
; DATOS m_cuenta: La escala de la cuenta de la gasolina: 8 notas, 36 cuadros,
;   0xFF
;   0x6ebf..0x6ed0  (17 bytes)
DATA_m_cuenta:
	defb 068h,001h,06ch,005h,070h,005h,072h,005h,076h,005h,07ah,005h,07eh,005h,080h,005h	; 6ebf  h.l.p.r.v.z.~...
	defb 0ffh	; 6ecf

; ----------------------------------------------------------------------
; DATOS m_desafio_c: La melodia del canal C antes de la ronda de desafio: 180
;   cuadros, 0xFF
;   0x6ed0..0x6f05  (53 bytes)
DATA_m_desafio_c:
	defb 020h,00ch,016h,006h,01ch,006h,020h,006h,026h,006h,02ah,006h,02eh,006h,038h,006h	; 6ed0   ..... .&.*...8.
	defb 034h,006h,038h,006h,000h,006h,03eh,00ch,038h,006h,034h,006h,020h,00ch,016h,006h	; 6ee0  4.8...>.8.4. ...
	defb 01ch,006h,020h,006h,026h,006h,02ah,006h,02eh,006h,038h,006h,034h,006h,02ah,006h	; 6ef0  .. .&.*...8.4.*.
	defb 02eh,006h,026h,00ch,0ffh	; 6f00

; ----------------------------------------------------------------------
; DATOS m_entrada_a: Canal A de la musica de entrada de las rondas normales:
;   771 cuadros, 0xFF
;   0x6f05..0x6f8a  (133 bytes)
DATA_m_entrada_a:
	defb 020h,00dh,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f05   . .8.8. . .8.8.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f15   . .8.8. . .8.8.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f25   . .8.8. . .8.8.
	defb 016h,00ch,016h,00ch,02eh,00ch,02eh,00ch,02eh,00ch,016h,00ch,01ah,00ch,01eh,00ch	; 6f35  ................
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f45   . .8.8. . .8.8.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f55   . .8.8. . .8.8.
	defb 020h,00ch,020h,00ch,038h,00ch,038h,00ch,020h,00ch,020h,00ch,038h,00ch,038h,00ch	; 6f65   . .8.8. . .8.8.
	defb 012h,001h,012h,00ch,02ah,00ch,016h,001h,016h,00ch,02eh,00ch,020h,00ch,038h,00ch	; 6f75  ....*....... .8.
	defb 038h,00ch,000h,00ch,0ffh	; 6f85

; ----------------------------------------------------------------------
; DATOS m_entrada_b: Canal B de la entrada: 769 cuadros, sin 0xFF; los 2
;   cuadros que faltan para que acabe el A lee el primer par de 0x701C (nota
;   0x5A)
;   0x6f8a..0x701c  (146 bytes)
DATA_m_entrada_b:
	defb 050h,00bh,000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,000h,00ch,056h,018h	; 6f8a  P...P.J.F.P...V.
	defb 050h,00ah,000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,000h,00ch,04ah,018h	; 6f9a  P...P.J.F.P...J.
	defb 050h,00ah,000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,056h,00ch,05ah,00ch	; 6faa  P...P.J.F.P.V.Z.
	defb 05ch,00ch,05eh,00ch,05ch,006h,05eh,006h,05ch,006h,05eh,006h,05ch,006h,05eh,004h	; 6fba  \.^.\.^.\.^.\.^.
	defb 000h,002h,05eh,014h,000h,004h,05eh,006h,05ah,006h,058h,006h,054h,006h,050h,00ah	; 6fca  ..^...^.Z.X.T.P.
	defb 000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,000h,00ch,056h,018h,050h,00ah	; 6fda  ..P.J.F.P...V.P.
	defb 000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,000h,00ch,04ah,018h,050h,00ah	; 6fea  ..P.J.F.P...J.P.
	defb 000h,002h,050h,00ch,04ah,00ch,046h,00ch,050h,00ch,056h,00ch,05ah,00ch,05ch,00ch	; 6ffa  ..P.J.F.P.V.Z.\.
	defb 068h,00ch,05eh,006h,05ah,006h,056h,00ch,050h,00ch,04ch,00ch,04eh,00ch,050h,00ch	; 700a  h.^.Z.V.P.L.N.P.
	defb 000h,00ch	; 701a

; ----------------------------------------------------------------------
; DATOS m_salida_c: Canal C de la musica de la salida: 249 cuadros (sin 0xFF;
;   el A la acaba)
;   0x701c..0x704e  (50 bytes)
DATA_m_salida_c:
	defb 05ah,00dh,05eh,004h,064h,00ch,06ch,010h,064h,004h,05eh,010h,05ah,00ch,05eh,004h	; 701c  Z.^.d.l.d.^.Z.^.
	defb 064h,00ch,06ah,010h,064h,004h,05eh,010h,05ah,00ch,05eh,004h,064h,00ch,06ch,010h	; 702c  d.j.d.^.Z.^.d.l.
	defb 064h,004h,06ch,00ch,06eh,004h,072h,00ch,06eh,004h,06ah,00ch,064h,004h,06ah,00ch	; 703c  d.l.n.r.n.j.d.j.
	defb 064h,00ch	; 704c

; ----------------------------------------------------------------------
; DATOS m_salida_b: Canal B de la salida: 249 cuadros
;   0x704e..0x706e  (32 bytes)
DATA_m_salida_b:
	defb 05ah,01dh,054h,010h,04ch,014h,05ah,01ch,052h,010h,04ch,014h,05ah,01ch,054h,010h	; 704e  Z.T.L.Z.R.L.Z.T.
	defb 04ch,010h,05ah,004h,052h,00ch,04ch,004h,048h,00ch,042h,004h,04ah,00ch,04ch,00ch	; 705e  L.Z.R.L.H.B.J.L.

; ----------------------------------------------------------------------
; DATOS m_salida_a: Canal A de la salida: 249 cuadros, 0xFF
;   0x706e..0x7093  (37 bytes)
DATA_m_salida_a:
	defb 01ch,011h,034h,010h,01ch,010h,034h,010h,01ch,010h,034h,010h,01ch,010h,034h,010h	; 706e  ..4...4...4...4.
	defb 01ch,010h,034h,010h,01ch,010h,034h,010h,00eh,00ch,026h,004h,012h,00ch,02ah,004h	; 707e  ..4...4...&...*.
	defb 01ch,00ch,034h,00ch,0ffh	; 708e

; ----------------------------------------------------------------------
; DATOS periodos: Los periodos del PSG de las notas, 73 palabras (la 0 es el
;   silencio, 0x0A88 la mas grave, 0x002C la mas aguda)
;   0x7093..0x7125  (146 bytes)
DATA_periodos:
	defb 000h,000h,088h,00ah,0f0h,009h,060h,009h,0dch,008h,05ch,008h,0e4h,007h,070h,007h	; 7093  ......`...\...p.
	defb 008h,007h,0a0h,006h,044h,006h,0e8h,005h,094h,005h,044h,005h,0f8h,004h,0b0h,004h	; 70a3  ....D.....D.....
	defb 06eh,004h,02eh,004h,0f2h,003h,0b8h,003h,084h,003h,050h,003h,022h,003h,0f4h,002h	; 70b3  n.........P."...
	defb 0cah,002h,0a2h,002h,07ch,002h,058h,002h,037h,002h,017h,002h,0f9h,001h,0dch,001h	; 70c3  ....|.X.7.......
	defb 0c2h,001h,0a8h,001h,091h,001h,07ah,001h,065h,001h,051h,001h,03eh,001h,02ch,001h	; 70d3  ......z.e.Q.>.,.
	defb 01bh,001h,00bh,001h,0fch,000h,0eeh,000h,0e1h,000h,0d4h,000h,0c8h,000h,0bdh,000h	; 70e3  ................
	defb 0b2h,000h,0a8h,000h,09fh,000h,096h,000h,08dh,000h,085h,000h,07eh,000h,077h,000h	; 70f3  ............~.w.
	defb 070h,000h,06ah,000h,064h,000h,05eh,000h,059h,000h,054h,000h,04fh,000h,04bh,000h	; 7103  p.j.d.^.Y.T.O.K.
	defb 046h,000h,042h,000h,03fh,000h,03bh,000h,038h,000h,035h,000h,032h,000h,02fh,000h	; 7113  F.B.?.;.8.5.2./.
	defb 02ch,000h	; 7123

; ======================================================================
; CODIGO 0x7125..0x720c  (231 bytes)
; ======================================================================



; ----------------------------------------------------------------------
; ===== LA GASOLINA Y LAS RONDAS =====
; ----------------------------------------------------------------------
gasolina:		; Cada 0xE0BA pasos (el ritmo de la ronda) gasta una decima (0xE0B8 cuenta 10) de la gasolina 0xE0B9; por debajo de 10 los colores de 0x079C/0x079D pasan a 0x81 y suena la alarma (0xE561), salvo al acabar la ronda o con la bandera de la gasolina; a 0, 0xE0C5 = sin gasolina
	ld hl,0e0b7h		;7125   ; el ritmo
	dec (hl)			;7128   ; baja
	ret nz			;7129
	ld a,(0e0bah)		;712a   ; vuelta a empezar
	ld (hl),a			;712d   ; la cuenta de nuevo
gasta_decima:		; Una decima de gasolina (la cuenta del final de ronda lo llama sin esperar al ritmo)
	ld hl,0e0b8h		;712e   ; las decimas
	dec (hl)			;7131   ; baja
	ret nz			;7132
	ld (hl),00ah		;7133   ; cada 10, una unidad
	inc hl			;7135   ; la gasolina
	ld a,(hl)			;7136   ; 10 o mas: sin alarma
	cp 00ah		;7137
	jr nc,L_7167		;7139
	and a			;713b   ; a 0: nada
	ret z			;713c
	ld hl,0079ch		;713d   ; los colores de la gasolina: rojo
	ld a,081h		;7140   ; rojo sobre negro: 0x81
	call 0004dh		;7142   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	ld hl,0079dh		;7145
	ld a,081h		;7148   ; 0x81
	call 0004dh		;714a   ; BIOS WRTVRM - Writes data in VRAM | WRTVRM
	ld hl,0e0b9h		;714d
	ld a,(0e561h)		;7150   ; la alarma ya sonada...
	and a			;7153
	jr nz,L_7167		;7154
	ld a,(0e0afh)		;7156   ; ...ronda acabada...
	and a			;7159
	jr nz,L_7167		;715a
	ld a,(0e0bbh)		;715c   ; ...o la L: sin alarma
	and a			;715f
	jr nz,L_7167		;7160
	ld a,001h		;7162   ; la alarma
	ld (0e561h),a		;7164
L_7167:
	dec (hl)			;7167   ; una unidad menos
	jr nz,indicador		;7168
	ld a,001h		;716a   ; acabada: sin gasolina
	ld (0e0c5h),a		;716c
indicador:		; El indicador de la gasolina en 0xE1E0: 8 caracteres, llenos (0xE7) hasta la gasolina / 8, el ultimo a medias (0xE8-0xEE, o 0xEF-0xF5 si queda menos de 7); a la fila 6 de la derecha en las dos paginas
	ld hl,0e1e0h		;716f   ; 8 blancos
	ld de,0e1e1h		;7172
	ld bc,00007h		;7175
	ld (hl),040h		;7178   ; el blanco
	ldir		;717a   ; en los 8
	ld a,(0e0b9h)		;717c   ; la gasolina: menos de 7...
	sub 007h		;717f
	jr nc,L_7189		;7181   ; 7 o mas
	add a,0efh		;7183   ; ...un solo caracter a medias (0xEF-0xF5)
	ld (hl),a			;7185   ; al primero
	jp L_7197		;7186   ; a VRAM
L_7189:
	ld (hl),0eeh		;7189   ; el ultimo: el borde lleno (0xEE)
L_718B:
	dec hl			;718b
	sub 008h		;718c   ; 8 por caracter lleno
	jr c,L_7194		;718e   ; menos de 8: el resto
	ld (hl),0e7h		;7190   ; lleno
	jr L_718B		;7192   ; otro lleno, hacia atras
L_7194:
	add a,0e8h		;7194   ; el resto, a medias (0xE8-0xEF)
	ld (hl),a			;7196
L_7197:
	ld de,004d7h		;7197   ; fila 6, columna 23 de la 0x0400...
	ld hl,0e1e0h		;719a
	ld bc,00008h		;719d   ; 8
	call 0005ch		;71a0   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM
	ld hl,0e1e0h		;71a3   ; ...y de la 0x1400
	ld de,014d7h		;71a6
	ld bc,00008h		;71a9   ; 8
	jp 0005ch		;71ac   ; BIOS LDIRVM - Block transfers to VRAM from memory | LDIRVM, y vuelve
ronda_datos:		; Los datos de la ronda (0xE0B0; desde la 20, las 16-19 una y otra vez): de 0x720C, 4 bytes: rocas 0xE09C, 0x10 * coches rojos 0xE0C0, ritmo de la gasolina 0xE0BA y el juego de velocidades 0xE0BF
	ld a,(0e0b0h)		;71af   ; la ronda...
	cp 014h		;71b2
	jr c,L_71BA		;71b4   ; ...hasta la 19
	and 003h		;71b6   ; 20 en adelante: (ronda & 3) + 16, las 16-19
	add a,010h		;71b8
L_71BA:
	dec a			;71ba   ; (ronda - 1) * 4
	add a,a			;71bb
	add a,a			;71bc
	ld c,a			;71bd
	ld b,000h		;71be
	ld hl,0720ch		;71c0
	add hl,bc			;71c3
	ld a,(hl)			;71c4   ; rocas
	ld (0e09ch),a		;71c5
	inc hl			;71c8
	ld a,(hl)			;71c9   ; coches rojos * 0x10
	ld (0e0c0h),a		;71ca
	inc hl			;71cd
	ld a,(hl)			;71ce   ; ritmo de la gasolina
	ld (0e0bah),a		;71cf
	inc hl			;71d2
	ld a,(hl)			;71d3   ; juego de velocidades
	ld (0e0bfh),a		;71d4
velocidades:		; Las velocidades segun las banderas que quedan (6 o mas, 3-5, menos de 3): de 0x7258 + 0xE0BF, 4 bytes: la de los coches rojos 0xE0C1 y la maxima del jugador 0xE0C3
	ld a,(0e0bfh)		;71d7
	push hl			;71da
	ld hl,07258h		;71db   ; su principio
	add a,l			;71de   ; + juego
	ld l,a			;71df
	ld a,000h		;71e0
	adc a,h			;71e2
	ld h,a			;71e3
	ld a,(0e0aeh)		;71e4   ; las banderas por coger: 6 o mas
	cp 006h		;71e7   ; 6 o mas
	jr nc,L_71F7		;71e9
	inc hl			;71eb   ; 3-5: el segundo par
	inc hl			;71ec
	inc hl			;71ed
	inc hl			;71ee
	cp 003h		;71ef   ; 3 o mas
	jr nc,L_71F7		;71f1
	inc hl			;71f3   ; menos de 3: el tercero
	inc hl			;71f4
	inc hl			;71f5
	inc hl			;71f6
L_71F7:
	ld a,(hl)			;71f7   ; la de los coches rojos
	ld (0e0c1h),a		;71f8   ; 0xE0C1: baja
	inc hl			;71fb
	ld a,(hl)			;71fc
	ld (0e0c2h),a		;71fd   ; 0xE0C2: alta
	inc hl			;7200
	ld a,(hl)			;7201   ; la maxima del jugador
	ld (0e0c3h),a		;7202   ; 0xE0C3: baja
	inc hl			;7205
	ld a,(hl)			;7206
	ld (0e0c4h),a		;7207   ; 0xE0C4: alta
	pop hl			;720a
	ret			;720b

; ----------------------------------------------------------------------
; DATOS rondas: Las rondas 1 a 19, 4 bytes cada una: rocas, 0x10 * coches
;   rojos, ritmo de la gasolina, juego de velocidades (desplazamiento en
;   0x7258). Las de desafio (3, 7, 11, 15, 19) llevan velocidades 0 para los
;   rojos
;   0x720c..0x7258  (76 bytes)
DATA_rondas:
	defb 000h,020h,009h,000h,002h,030h,009h,00ch,005h,070h,007h,018h,004h,030h,008h,024h	; 720c  . ...0...p...0.$
	defb 005h,040h,008h,030h,006h,050h,007h,03ch,007h,070h,007h,048h,005h,050h,007h,054h	; 721c  .@.0.P.<.p.H.P.T
	defb 006h,050h,006h,060h,007h,050h,006h,06ch,00ah,070h,006h,078h,006h,060h,006h,084h	; 722c  .P.`.P.l.p.x.`..
	defb 007h,060h,006h,090h,008h,070h,006h,09ch,00ah,070h,006h,078h,008h,070h,005h,09ch	; 723c  .`...p...p.x.p..
	defb 009h,070h,005h,0a8h,00ah,070h,005h,0a8h,00ch,070h,005h,0b4h	; 724c  .p...p...p..

; ----------------------------------------------------------------------
; DATOS velocidades: 16 juegos de velocidades de 12 bytes: tres pares (rojos,
;   jugador) de 16 bits, para 6 o mas banderas por coger, 3-5 y menos de 3.
;   0x0300 es una casilla (0x18) cada 8 pasos
;   0x7258..0x7318  (192 bytes)
DATA_velocidades:
	defb 000h,003h,000h,003h,020h,003h,000h,003h,020h,003h,000h,003h,020h,003h,000h,003h	; 7258  .... ... ... ...
	defb 030h,003h,000h,003h,030h,003h,000h,003h,000h,000h,000h,004h,000h,000h,000h,004h	; 7268  0...0...........
	defb 000h,000h,000h,004h,020h,003h,000h,003h,040h,003h,000h,003h,040h,003h,000h,003h	; 7278  .... ...@...@...
	defb 040h,003h,000h,003h,050h,003h,000h,003h,050h,003h,000h,003h,050h,003h,000h,003h	; 7288  @...P...P...P...
	defb 060h,003h,000h,003h,060h,003h,000h,003h,000h,000h,000h,004h,000h,000h,000h,004h	; 7298  `...`...........
	defb 000h,000h,000h,004h,040h,003h,000h,003h,050h,003h,000h,003h,050h,003h,000h,003h	; 72a8  ....@...P...P...
	defb 050h,003h,000h,003h,060h,003h,000h,003h,060h,003h,000h,003h,050h,003h,000h,003h	; 72b8  P...`...`...P...
	defb 070h,003h,000h,003h,070h,003h,000h,003h,000h,000h,000h,004h,000h,000h,000h,004h	; 72c8  p...p...........
	defb 000h,000h,000h,004h,040h,003h,000h,003h,050h,003h,000h,003h,050h,003h,000h,003h	; 72d8  ....@...P...P...
	defb 060h,003h,000h,003h,070h,003h,000h,003h,070h,003h,000h,003h,070h,003h,000h,003h	; 72e8  `...p...p...p...
	defb 070h,003h,000h,003h,070h,003h,000h,003h,080h,003h,000h,003h,080h,003h,000h,003h	; 72f8  p...p...........
	defb 080h,003h,000h,003h,000h,000h,000h,004h,000h,000h,000h,004h,000h,000h,000h,004h	; 7308  ................

; ----------------------------------------------------------------------
; DATOS relleno: 0xFF hasta los laberintos: sin uso
;   0x7318..0x7c00  (2280 bytes)
DATA_relleno:
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7318  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7328  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7338  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7348  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7358  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7368  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7378  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7388  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7398  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 73f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7408  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7418  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7428  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7438  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7448  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7458  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7468  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7478  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7488  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7498  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 74f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7508  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7518  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7528  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7538  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7548  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7558  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7568  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7578  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7588  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7598  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 75f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7608  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7618  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7628  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7638  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7648  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7658  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7668  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7678  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7688  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7698  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 76f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7708  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7718  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7728  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7738  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7748  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7758  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7768  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7778  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7788  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7798  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 77f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7808  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7818  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7828  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7838  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7848  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7858  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7868  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7878  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7888  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7898  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 78f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7908  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7918  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7928  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7938  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7948  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7958  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7968  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7978  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7988  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7998  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79a8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79b8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79c8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79d8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79e8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 79f8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a08  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a18  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a28  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a38  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a48  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a58  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a68  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a78  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a88  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7a98  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7aa8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ab8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ac8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ad8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ae8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7af8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b08  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b18  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b28  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b38  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b48  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b58  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b68  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b78  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b88  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7b98  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7ba8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7bb8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7bc8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7bd8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7be8  ................
	defb 0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh,0ffh	; 7bf8  ........

; ----------------------------------------------------------------------
; DATOS laberintos: Los 4 laberintos (uno cada 4 rondas, por los bits 2-3),
;   0x100 bytes: 56 filas de 4 bytes (32 casillas, bit a 1 = pared, el bit 7 a
;   la izquierda) y en 0xE0 las 16 casillas (columna, fila) donde pueden ir
;   las rocas, algunas repetidas
;   0x7c00..0x8000  (1024 bytes)
DATA_laberintos:
	defb 000h,001h,0feh,000h,077h,0d8h,01eh,0feh,077h,0d8h,01eh,000h,000h,000h,000h,0eeh	; 7c00  ....w...w.......
	defb 07eh,0f8h,01eh,0eeh,000h,001h,0deh,000h,00fh,0d7h,0deh,0feh,020h,057h,000h,000h	; 7c10  ~........... W..
	defb 02fh,057h,077h,0fdh,028h,057h,070h,005h,02bh,050h,074h,005h,02bh,057h,075h,0f5h	; 7c20  /Ww.(Wp.+Pt.+Wu.
	defb 068h,057h,075h,0f5h,06bh,0d0h,004h,005h,008h,017h,067h,03dh,06bh,0f7h,067h,03dh	; 7c30  hWu.k.....g=k.g=
	defb 060h,007h,067h,03dh,07fh,0f7h,000h,001h,003h,000h,000h,03bh,07bh,07fh,03fh,03bh	; 7c40  `.g=.......;{.?;
	defb 078h,007h,03fh,003h,07bh,077h,003h,039h,003h,070h,033h,039h,0bfh,07fh,033h,03dh	; 7c50  x.?.{w.9.p39..3=
	defb 080h,000h,030h,001h,0bfh,07fh,03fh,03dh,0bfh,07fh,03fh,03dh,080h,000h,000h,001h	; 7c60  ..0...?=..?=....
	defb 0bbh,07bh,03bh,03dh,0bbh,07bh,03bh,03dh,0bbh,060h,003h,031h,0bbh,06bh,03bh,035h	; 7c70  .{;=.{;=.`.1.k;5
	defb 080h,003h,038h,035h,0b7h,07bh,003h,004h,037h,07bh,03bh,03eh,000h,01bh,03bh,03eh	; 7c80  ..85.{..7{;>..;>
	defb 03dh,0c0h,000h,000h,03dh,0c0h,000h,000h,000h,076h,0efh,036h,037h,076h,0efh,036h	; 7c90  =...=....v.67v.6
	defb 037h,070h,00fh,036h,037h,076h,0e0h,030h,030h,006h,00bh,036h,037h,0deh,0ebh,036h	; 7ca0  7p.67v.00..67..6
	defb 037h,0deh,0ebh,036h,000h,000h,008h,006h,0ddh,0beh,0ebh,036h,0ddh,0beh,0ebh,036h	; 7cb0  7..6.......6...6
	defb 0c0h,000h,003h,036h,0ddh,0aah,0abh,036h,0ddh,0aah,0abh,000h,00ch,02ah,0a8h,03eh	; 7cc0  ...6...6.....*.>
	defb 061h,0aah,0abh,03eh,06fh,0aah,0abh,006h,06fh,0aah,0abh,036h,000h,000h,000h,030h	; 7cd0  a..>o...o..6...0
	defb 00bh,005h,017h,005h,017h,005h,015h,009h,015h,009h,001h,00eh,001h,00eh,005h,00fh	; 7ce0  ................
	defb 018h,011h,018h,011h,006h,014h,014h,016h,011h,01bh,00bh,020h,001h,023h,01ch,02bh	; 7cf0  ........... .#.+
	defb 0ffh,0f8h,000h,000h,080h,00ah,0afh,0deh,0bdh,0eah,0afh,0deh,0a0h,02ah,0a0h,002h	; 7d00  .............*..
	defb 0adh,0aah,0aeh,0dah,0a8h,0aah,0aeh,0dah,0a8h,0a8h,000h,000h,0aah,0aah,0dbh,0fah	; 7d10  ................
	defb 0aah,0aah,0dah,002h,08ah,082h,0dah,0fah,0aah,0aah,0dah,082h,0a8h,0a8h,000h,03ah	; 7d20  ...............:
	defb 0a8h,0aah,0dah,082h,0adh,0aah,0dah,0fah,0a0h,02ah,0dah,002h,0bdh,0eah,0dbh,0fah	; 7d30  .........*......
	defb 080h,008h,000h,000h,0fdh,0fah,0dbh,07ah,000h,002h,0dbh,07ah,0adh,0eeh,0c0h,002h	; 7d40  .......z...z....
	defb 0adh,0eeh,0fbh,0dah,0adh,0eeh,0fbh,0dah,0adh,0eeh,0fbh,0dah,020h,000h,003h,0dah	; 7d50  ............ ...
	defb 02eh,0f7h,0e0h,000h,02eh,0c1h,000h,000h,020h,0ddh,07bh,0beh,02eh,0ddh,07bh,0beh	; 7d60  ........ .{...{.
	defb 02eh,0dch,07bh,0beh,000h,000h,071h,0b0h,02eh,07ch,075h,0b6h,02eh,07ch,075h,0b6h	; 7d70  ..{...q..|u..|u.
	defb 028h,01ch,000h,006h,008h,01ch,075h,0b6h,029h,09ch,075h,0b6h,029h,09ch,071h,0b0h	; 7d80  (.....u.).u.).q.
	defb 028h,000h,07bh,0beh,02fh,0ech,07bh,0beh,000h,00ch,078h,000h,06dh,0ach,07bh,0feh	; 7d90  (.{./.{...x.m.{.
	defb 06dh,0a0h,003h,000h,000h,00eh,0dbh,076h,06dh,0aeh,018h,006h,06dh,0aeh,0fbh,0feh	; 7da0  m......vm...m...
	defb 000h,020h,000h,000h,06dh,0aeh,0efh,0bbh,06dh,0aeh,0efh,0bbh,000h,000h,003h,0bbh	; 7db0  . ..m...m.......
	defb 0efh,06ah,0a8h,000h,0efh,02ah,0abh,0beh,0efh,0aah,0a8h,000h,001h,0aah,0abh,0f6h	; 7dc0  .j...*..........
	defb 06dh,0aah,0aah,006h,06ch,000h,002h,0f6h,06dh,0beh,0fah,0f6h,000h,000h,000h,000h	; 7dd0  m...l...m.......
	defb 018h,003h,016h,00bh,01fh,00bh,014h,010h,014h,010h,001h,018h,001h,018h,016h,020h	; 7de0  ............... 
	defb 016h,020h,01fh,020h,00ch,024h,01ah,028h,003h,029h,017h,030h,007h,035h,007h,035h	; 7df0  . . .$.(.).0.5.5
	defb 000h,000h,00eh,000h,03fh,07ah,0aeh,0eeh,020h,07ah,0a0h,0e0h,020h,07ah,0aeh,0eeh	; 7e00  ....?z.. z.. z..
	defb 020h,002h,0aeh,00eh,03fh,0dah,0afh,0beh,00fh,0d8h,00fh,0beh,02fh,0deh,0e0h,000h	; 7e10   ...?......./...
	defb 020h,000h,0efh,0b2h,02dh,0deh,0efh,0b2h,02dh,0deh,000h,032h,001h,0deh,0afh,0b2h	; 7e20   ...-...-..2....
	defb 07dh,0deh,0afh,0b2h,07dh,0c0h,0afh,0b0h,07dh,0deh,0ach,002h,07dh,0deh,02dh,0f2h	; 7e30  }...}...}...}.-.
	defb 000h,01eh,0adh,0f2h,07dh,0deh,0adh,0f2h,07dh,0deh,0adh,0f2h,07dh,0c0h,000h,000h	; 7e40  ....}...}...}...
	defb 07dh,0f6h,00fh,06ch,060h,037h,0ffh,06ch,067h,034h,001h,06dh,007h,005h,09dh,06dh	; 7e50  }..l`7.lg4.m...m
	defb 060h,034h,001h,061h,07dh,0f5h,09dh,07dh,07dh,0f4h,001h,07dh,07dh,0f7h,09fh,001h	; 7e60  `4.a}..}}..}}...
	defb 000h,007h,09fh,07dh,000h,007h,09fh,07dh,06dh,0b0h,000h,000h,06dh,0b0h,000h,000h	; 7e70  ...}...}m...m...
	defb 06dh,0b7h,0deh,0feh,00dh,087h,0deh,0feh,07dh,0efh,0deh,01eh,07dh,0efh,006h,0deh	; 7e80  m.......}...}...
	defb 000h,000h,076h,0c6h,07dh,0efh,070h,0f6h,07dh,0efh,006h,0f0h,00dh,08fh,076h,0feh	; 7e90  ..v.}.p.}.....v.
	defb 06dh,0b8h,076h,0feh,06dh,083h,000h,000h,06dh,0b7h,07bh,0deh,060h,037h,07bh,0deh	; 7ea0  m.v.m...m.{.`7{.
	defb 07dh,080h,01bh,0deh,07dh,0aeh,0d8h,000h,000h,02eh,0dbh,0feh,07fh,0a0h,000h,000h	; 7eb0  }...}...........
	defb 07fh,0aah,0abh,0beh,070h,02ah,0aah,020h,077h,0aah,0aah,0aah,007h,0aah,0aah,0aah	; 7ec0  ....p*. w.......
	defb 07fh,0aah,0aah,0aah,070h,000h,002h,082h,077h,0bfh,0bah,0fah,000h,000h,000h,000h	; 7ed0  ....p...w.......
	defb 01bh,002h,008h,003h,008h,003h,00ch,008h,000h,00ah,01eh,00dh,011h,00eh,011h,00eh	; 7ee0  ................
	defb 006h,013h,01eh,014h,00ch,021h,00ch,021h,014h,025h,014h,025h,01ch,02dh,007h,02eh	; 7ef0  .....!.!.%.%.-..
	defb 000h,000h,000h,000h,07fh,078h,01dh,0feh,01fh,078h,01dh,0feh,04fh,078h,01ch,000h	; 7f00  .....x...x..Ox..
	defb 067h,07ah,05eh,0f4h,070h,01ah,05eh,0f4h,07bh,0dah,05eh,0f4h,07bh,082h,040h,074h	; 7f10  gz^.p.^.{.^.{.@t
	defb 07bh,0bah,05fh,074h,07bh,09ah,05fh,074h,003h,0dah,05fh,074h,077h,0d8h,01fh,004h	; 7f20  {._t{._t.._tw...
	defb 070h,01eh,07fh,0b4h,07dh,0deh,07fh,0b4h,07dh,0d0h,00fh,0b4h,07dh,0d0h,00fh,0b0h	; 7f30  p...}...}...}...
	defb 07dh,0d3h,0cfh,0bch,000h,003h,0c0h,000h,000h,003h,0c0h,05eh,0ddh,0f3h,0cdh,01eh	; 7f40  }..........^....
	defb 0ddh,0f0h,00dh,0deh,0ddh,0f0h,008h,042h,000h,01eh,07bh,07ah,0ddh,0deh,063h,000h	; 7f50  .......B..{z..c.
	defb 0ddh,0deh,06fh,0dah,0ddh,0deh,06eh,01ah,0c0h,000h,06eh,0fah,0ddh,0d6h,06eh,0fah	; 7f60  ..o...n...n...n.
	defb 0ddh,0d6h,06eh,0fah,00dh,0d6h,06eh,0fah,060h,000h,000h,0f0h,060h,00eh,06eh,0f6h	; 7f70  ..n...n.`...`.n.
	defb 06fh,0eeh,06eh,0f0h,020h,02eh,06eh,0f7h,027h,02eh,06ch,037h,020h,02eh,06dh,087h	; 7f80  o.n. .n.'.l7 .m.
	defb 02fh,020h,06dh,0bfh,001h,02eh,001h,0bfh,02dh,02eh,06ch,000h,02dh,02eh,06dh,0beh	; 7f90  / m.....-.l.-.m.
	defb 025h,02eh,06dh,0b8h,035h,02eh,060h,03ah,035h,02eh,06dh,0bah,071h,02eh,06dh,080h	; 7fa0  %.m.5.`:5.m.q.m.
	defb 07dh,02eh,06fh,0beh,07dh,02eh,06fh,0a2h,040h,000h,000h,00ah,055h,02ah,0abh,06ah	; 7fb0  }.o.}.o.@...U*.j
	defb 055h,02ah,0abh,06ah,015h,02ah,0abh,062h,075h,02ah,0abh,06ah,005h,02ah,0abh,06ah	; 7fc0  U*.j.*.bu*.j.*.j
	defb 07dh,020h,003h,06ah,07dh,02fh,0fbh,060h,001h,020h,000h,07eh,000h,000h,000h,000h	; 7fd0  } .j}/.`. .~....
	defb 01fh,004h,01fh,004h,01fh,00fh,018h,011h,018h,011h,006h,014h,010h,016h,010h,016h	; 7fe0  ................
	defb 00bh,01eh,00fh,021h,000h,022h,008h,023h,008h,023h,017h,026h,017h,036h,005h,037h	; 7ff0  ...!.".#.#.&.6.7
