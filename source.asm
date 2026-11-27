INCLUDE Irvine32.inc

MAX_FILE_SIZE   EQU 1048576             ; max 1 MB file allow h (bss me safe rehta h)
MAX_PATH_LEN    EQU 260                 ; windows filename max length
MIN_BMP_HEADER  EQU 54                  ; 14 file header + 40 info header = 54 bytes

GetFilename     PROTO, pPrompt:PTR BYTE, pBuf:PTR BYTE, maxLen:DWORD
StrEqualNoCase  PROTO, pStr1:PTR BYTE, pStr2:PTR BYTE
LoadBMP         PROTO, pFilename:PTR BYTE, pBuf:PTR BYTE, bufCap:DWORD, pOutSize:PTR DWORD
ValidateHeader  PROTO, pBuf:PTR BYTE, fSize:DWORD
GetBlurType     PROTO
GetBlurLevel    PROTO, bType:DWORD
GetRegionInput  PROTO, pX1:PTR DWORD, pY1:PTR DWORD, pX2:PTR DWORD, pY2:PTR DWORD
CopyBuffer      PROTO, pSrc:PTR BYTE, pDst:PTR BYTE, nBytes:DWORD
GetPixelAddr    PROTO, pBuf:PTR BYTE, x:DWORD, y:DWORD
BoxBlur         PROTO, pSrc:PTR BYTE, pDst:PTR BYTE, radiusX:DWORD, radiusY:DWORD, x1:DWORD, y1:DWORD, x2:DWORD, y2:DWORD
SaveBMP         PROTO, pFilename:PTR BYTE, pBuf:PTR BYTE, nBytes:DWORD
PrintDec        PROTO, val:DWORD

.data
promptInFile    BYTE "Enter input BMP filename: ", 0
promptOutFile   BYTE "Enter output BMP filename: ", 0
msgLoaded       BYTE "File loaded. Size (bytes): ", 0
msgValidBMP     BYTE "--- Valid 24-bit Uncompressed BMP ---", 0
msgWidth        BYTE "Width:             ", 0
msgHeight       BYTE "Height:           ", 0
msgBpp          BYTE "Bits Per Pixel:    ", 0
msgOffset       BYTE "Pixel Data Offset: ", 0
msgRowSize      BYTE "Padded Row Size:   ", 0

menuTypeTitle   BYTE "Select Blur Type:", 0
menuTypeOpt1    BYTE "  1. Box blur (equal X and Y)", 0
menuTypeOpt2    BYTE "  2. Horizontal motion blur (X only)", 0
menuTypeOpt3    BYTE "  3. Vertical motion blur (Y only)", 0
promptBlurType  BYTE "Enter choice (1-3): ", 0

menuBlurTitle   BYTE "Select Blur Strength:", 0
menuBlurOpt1    BYTE "  1. Level 1 - 3x3 window (radius 1)", 0
menuBlurOpt2    BYTE "  2. Level 2 - 5x5 window (radius 2)", 0
menuBlurOpt3    BYTE "  3. Level 3 - 9x9 window (radius 4)", 0
menuMotOpt1     BYTE "  1. Level 1 - 7 px streak  (radius 3)", 0
menuMotOpt2     BYTE "  2. Level 2 - 15 px streak (radius 7)", 0
menuMotOpt3     BYTE "  3. Level 3 - 31 px streak (radius 15)", 0
promptBlurLvl   BYTE "Enter choice (1-3): ", 0

menuRegTitle    BYTE "Select Blur Region:", 0
menuRegOpt1     BYTE "  1. Whole image [Default - press Enter]", 0
menuRegOpt2     BYTE "  2. Custom rectangle (x1, y1, x2, y2)", 0
promptRegChoice BYTE "Enter choice (1-2, Enter=1): ", 0
msgCoordNote    BYTE "Note: (0,0) is TOP-LEFT (mapped internally to bottom-up BMP rows).", 0
msgValidX       BYTE "Valid X range: 0 .. ", 0
msgValidY       BYTE "  |  Valid Y range: 0 .. ", 0
promptX1        BYTE "Enter x1 (left):   ", 0
promptY1        BYTE "Enter y1 (top):    ", 0
promptX2        BYTE "Enter x2 (right):  ", 0
promptY2        BYTE "Enter y2 (bottom): ", 0

msgBlurring     BYTE "Applying blur (radiusX=", 0
msgBlurMid      BYTE ", radiusY=", 0
msgBlurEnd      BYTE ")...", 0
msgSaved        BYTE "Output BMP saved successfully!", 0

errEmptyInput   BYTE "Error: Filename cannot be empty.", 0
errOpenFile     BYTE "Error: Could not open input file.", 0
errReadFile     BYTE "Error: Failed to read from file.", 0
errEmptyFile    BYTE "Error: File is empty (0 bytes).", 0
errTooLarge     BYTE "Error: File exceeds 1 MB buffer limit.", 0
errNotBMP       BYTE "Error: Wrong format (not a valid BMP file).", 0
errBadBpp       BYTE "Error: Unsupported bit depth (only 24-bit BMP is supported).", 0
errBadComp      BYTE "Error: Unsupported compression (must be uncompressed BI_RGB).", 0
errBadDims      BYTE "Error: Invalid dimensions (width and height must be > 0).", 0
errDataBounds   BYTE "Error: Corrupt BMP (pixel data exceeds file size or buffer).", 0
errBadType      BYTE "Error: Invalid blur type. Please enter 1, 2, or 3.", 0
errBadLevel     BYTE "Error: Invalid choice. Please enter 1, 2, or 3.", 0
errBadRegChoice BYTE "Error: Enter 1, 2, or press Enter for default.", 0
errBadCoordX    BYTE "Error: X out of bounds (must be within image width).", 0
errBadCoordY    BYTE "Error: Y out of bounds (must be within image height).", 0
errBadOrderX    BYTE "Error: x2 must be >= x1 and within image width.", 0
errBadOrderY    BYTE "Error: y2 must be >= y1 and within image height.", 0
errSameFile     BYTE "Error: Output filename must differ from input filename.", 0
errCreateFile   BYTE "Error: Could not create output file.", 0
errWriteFile    BYTE "Error: Failed to write output file.", 0

inFilename      BYTE MAX_PATH_LEN DUP(0)
outFilename     BYTE MAX_PATH_LEN DUP(0)
fileSize        DWORD 0
pixelOffset     DWORD 0
imgWidth        DWORD 0
imgHeight       DWORD 0
imgBpp          DWORD 0
rowSize         DWORD 0
blurType        DWORD 1
blurRadius      DWORD 1
blurRadX        DWORD 1
blurRadY        DWORD 1
regX1           DWORD 0
regY1           DWORD 0
regX2           DWORD 0
regY2           DWORD 0

.data?
srcBuffer       BYTE (MAX_FILE_SIZE + 1) DUP(?) ; +1 byte isliye taake 1MB se bari file detect ho jaye
dstBuffer       BYTE MAX_FILE_SIZE DUP(?)       ; blurred output yahan banega (input safe rahega)

.code
main PROC
    ; input filename lo aur file read kro
    INVOKE GetFilename, ADDR promptInFile, ADDR inFilename, SIZEOF inFilename
    INVOKE LoadBMP, ADDR inFilename, ADDR srcBuffer, SIZEOF srcBuffer, ADDR fileSize
    test eax, eax                       ; 0 aya matlab error, program band kro
    jz exit_program

    mov edx, OFFSET msgLoaded
    call WriteString
    INVOKE PrintDec, fileSize
    call Crlf

    ; BMP header check kro (BM, 24-bit, uncompressed, size)
    INVOKE ValidateHeader, ADDR srcBuffer, fileSize
    test eax, eax
    jz exit_program

    ; header info print krna
    call Crlf
    mov edx, OFFSET msgValidBMP
    call WriteString
    call Crlf

    mov edx, OFFSET msgWidth
    call WriteString
    INVOKE PrintDec, imgWidth
    call Crlf

    mov edx, OFFSET msgHeight
    call WriteString
    INVOKE PrintDec, imgHeight
    call Crlf

    mov edx, OFFSET msgBpp
    call WriteString
    INVOKE PrintDec, imgBpp
    call Crlf

    mov edx, OFFSET msgOffset
    call WriteString
    INVOKE PrintDec, pixelOffset
    call Crlf

    mov edx, OFFSET msgRowSize
    call WriteString
    INVOKE PrintDec, rowSize
    call Crlf
    call Crlf

    ; blur type aur strength level pucho
    INVOKE GetBlurType
    mov blurType, eax
    call Crlf

    INVOKE GetBlurLevel, blurType
    mov blurRadius, eax

    ; type k hisab se radiusX aur radiusY set kro
    cmp blurType, 1
    je set_box_radii
    cmp blurType, 2
    je set_h_motion

    ; vertical motion: X=0, Y=radius (sirf upar neeche average)
    mov blurRadX, 0
    mov eax, blurRadius
    mov blurRadY, eax
    jmp radii_ready

set_h_motion:
    ; horizontal motion: X=radius, Y=0 (sirf left right average)
    mov eax, blurRadius
    mov blurRadX, eax
    mov blurRadY, 0
    jmp radii_ready

set_box_radii:
    ; normal box blur: dono side same radius
    mov eax, blurRadius
    mov blurRadX, eax
    mov blurRadY, eax

radii_ready:
    call Crlf

    ; region pucho (Enter dabane pe poori image blur hogi)
    INVOKE GetRegionInput, ADDR regX1, ADDR regY1, ADDR regX2, ADDR regY2

    ; pehle poora srcBuffer copy kro taake header aur padding bytes same rahen
    INVOKE CopyBuffer, ADDR srcBuffer, ADDR dstBuffer, fileSize

    ; ab sirf target pixels blur krke dstBuffer me likho
    call Crlf
    mov edx, OFFSET msgBlurring
    call WriteString
    INVOKE PrintDec, blurRadX
    mov edx, OFFSET msgBlurMid
    call WriteString
    INVOKE PrintDec, blurRadY
    mov edx, OFFSET msgBlurEnd
    call WriteString
    call Crlf

    INVOKE BoxBlur, ADDR srcBuffer, ADDR dstBuffer, blurRadX, blurRadY, regX1, regY1, regX2, regY2

ask_out_file:
    ; new output filename lo, input file k naam se match nahi hona chahiye
    INVOKE GetFilename, ADDR promptOutFile, ADDR outFilename, SIZEOF outFilename
    INVOKE StrEqualNoCase, ADDR inFilename, ADDR outFilename
    test eax, eax                       ; 1 aya matlab same naam likh dia
    jz do_save

    mov edx, OFFSET errSameFile
    call WriteString
    call Crlf
    jmp ask_out_file

do_save:
    INVOKE SaveBMP, ADDR outFilename, ADDR dstBuffer, fileSize
    test eax, eax
    jz exit_program

    mov edx, OFFSET msgSaved
    call WriteString
    call Crlf

exit_program:
    INVOKE ExitProcess, 0
main ENDP

; =============================================================================
; GetFilename: user se non-empty filename leta h
; Registers: sab USES se save rehte hain
; =============================================================================
GetFilename PROC USES eax ecx edx,
    pPrompt:PTR BYTE,
    pBuf:PTR BYTE,
    maxLen:DWORD

ask_loop:
    mov edx, pPrompt
    call WriteString

    mov edx, pBuf
    mov ecx, maxLen
    call ReadString                     ; EAX me string length aati h

    test eax, eax                       ; khali Enter dabaya to dubara pucho
    jnz got_name

    mov edx, OFFSET errEmptyInput
    call WriteString
    call Crlf
    jmp ask_loop

got_name:
    ret
GetFilename ENDP

; =============================================================================
; StrEqualNoCase: do strings compare krta h (capital/small letter ignore krke)
; Return: EAX = 1 agar same hain, 0 agar alag hain
; =============================================================================
StrEqualNoCase PROC USES ebx esi edi,
    pStr1:PTR BYTE,
    pStr2:PTR BYTE

    mov esi, pStr1
    mov edi, pStr2

cmp_loop:
    mov al, [esi]
    mov bl, [edi]

    cmp al, 'A'
    jb chk_bl
    cmp al, 'Z'
    ja chk_bl
    add al, 32                          ; A-Z ko lowercase a-z bnaya

chk_bl:
    cmp bl, 'A'
    jb do_cmp
    cmp bl, 'Z'
    ja do_cmp
    add bl, 32                          ; dusri string ko bhi lowercase bnaya

do_cmp:
    cmp al, bl
    jne not_equal

    test al, al                         ; null character 0 pe pohanch gye = same
    jz is_equal

    inc esi
    inc edi
    jmp cmp_loop

is_equal:
    mov eax, 1
    ret

not_equal:
    xor eax, eax
    ret
StrEqualNoCase ENDP

; =============================================================================
; LoadBMP: file open krke buffer me read krta h aur size check krta h
; Return: EAX = 1 (ok), 0 (error)
; =============================================================================
LoadBMP PROC USES ebx ecx edx esi,
    pFilename:PTR BYTE,
    pBuf:PTR BYTE,
    bufCap:DWORD,
    pOutSize:PTR DWORD

    LOCAL fileHandle:DWORD
    LOCAL bytesRead:DWORD

    mov edx, pFilename
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE       ; -1 aya matlab file nahi mili ya open nahi hui
    je err_open
    mov fileHandle, eax

    mov eax, fileHandle
    mov edx, pBuf
    mov ecx, bufCap
    call ReadFromFile                   ; CF=1 matlab read fail, EAX = bytes read
    jc err_read_close                   ; error pe bhi handle close krna zaroori h
    mov bytesRead, eax

    mov eax, fileHandle
    call CloseFile

    mov eax, bytesRead
    test eax, eax                       ; 0 byte file invalid h
    jz err_empty

    cmp eax, MAX_FILE_SIZE              ; agar 1MB+1 read hua to file limit se bari h
    ja err_size

    mov esi, pOutSize
    mov [esi], eax                      ; pointer k through fileSize wapas store kia

    mov eax, 1
    ret

err_read_close:
    mov eax, fileHandle
    call CloseFile
    mov edx, OFFSET errReadFile
    call WriteString
    call Crlf
    xor eax, eax
    ret

err_open:
    mov edx, OFFSET errOpenFile
    call WriteString
    call Crlf
    xor eax, eax
    ret

err_empty:
    mov edx, OFFSET errEmptyFile
    call WriteString
    call Crlf
    xor eax, eax
    ret

err_size:
    mov edx, OFFSET errTooLarge
    call WriteString
    call Crlf
    xor eax, eax
    ret
LoadBMP ENDP

; =============================================================================
; ValidateHeader: BMP header parse aur validate krta h + rowSize nikalta h
; Return: EAX = 1 (valid 24-bit BMP), 0 (invalid)
; =============================================================================
ValidateHeader PROC USES ebx ecx edx esi,
    pBuf:PTR BYTE,
    fSize:DWORD

    mov esi, pBuf

    cmp fSize, MIN_BMP_HEADER           ; 54 bytes se choti file BMP ho hi nahi sakti
    jb err_format

    cmp BYTE PTR [esi], 'B'             ; pehle 2 bytes 'BM' hone chahiye
    jne err_format
    cmp BYTE PTR [esi + 1], 'M'
    jne err_format

    mov eax, DWORD PTR [esi + 14]       ; DIB header size kam az kam 40 hota h
    cmp eax, 40
    jb err_format

    mov eax, DWORD PTR [esi + 18]       ; width (offset 18) > 0 honi chahiye
    cmp eax, 0
    jle err_dims                        ; signed jle: 0 aur negative dono reject
    mov imgWidth, eax

    mov eax, DWORD PTR [esi + 22]       ; height (offset 22) > 0 (bottom-up BMP)
    cmp eax, 0
    jle err_dims
    mov imgHeight, eax

    movzx eax, WORD PTR [esi + 28]      ; bpp 2-byte WORD h, movzx se upper bits 0 kiye
    mov imgBpp, eax
    cmp eax, 24                         ; sirf 24-bit allow h
    jne err_bpp

    mov eax, DWORD PTR [esi + 30]       ; compression (offset 30) 0 = uncompressed
    test eax, eax
    jnz err_comp

    mov eax, DWORD PTR [esi + 10]       ; pixel data kahan se start ho raha h (offset 10)
    cmp eax, MIN_BMP_HEADER
    jb err_format
    cmp eax, fSize
    jae err_bounds
    mov pixelOffset, eax

    ; row padding formula: (width*3 + 3) AND 0FFFFFFFCh (har row 4 ka multiple)
    mov eax, imgWidth
    cmp eax, (MAX_FILE_SIZE / 3)        ; overflow se bachne k liye width limit check
    ja err_bounds
    lea eax, [eax + eax*2]              ; EAX = width * 3
    add eax, 3
    and eax, 0FFFFFFFCh                 ; last 2 bits clear = 4 se divisible
    mov rowSize, eax

    ; check kro k pixelOffset + (rowSize * height) file size se bahar na jaye
    mul imgHeight
    test edx, edx                       ; EDX != 0 matlab 32-bit multiply overflow hua
    jnz err_bounds
    add eax, pixelOffset
    jc err_bounds
    cmp eax, fSize
    ja err_bounds

    mov eax, 1
    ret

err_format:
    mov edx, OFFSET errNotBMP
    jmp print_err_exit

err_dims:
    mov edx, OFFSET errBadDims
    jmp print_err_exit

err_bpp:
    mov edx, OFFSET errBadBpp
    jmp print_err_exit

err_comp:
    mov edx, OFFSET errBadComp
    jmp print_err_exit

err_bounds:
    mov edx, OFFSET errDataBounds

print_err_exit:
    call WriteString
    call Crlf
    xor eax, eax
    ret
ValidateHeader ENDP

; =============================================================================
; GetBlurType: 1=Box, 2=Horizontal motion, 3=Vertical motion
; Return: EAX = 1, 2, or 3
; =============================================================================
GetBlurType PROC USES edx

    mov edx, OFFSET menuTypeTitle
    call WriteString
    call Crlf
    mov edx, OFFSET menuTypeOpt1
    call WriteString
    call Crlf
    mov edx, OFFSET menuTypeOpt2
    call WriteString
    call Crlf
    mov edx, OFFSET menuTypeOpt3
    call WriteString
    call Crlf

type_prompt:
    mov edx, OFFSET promptBlurType
    call WriteString
    call ReadDec                        ; ghalat ya empty input pe CF=1 hota h
    jc bad_type

    cmp eax, 1
    jb bad_type
    cmp eax, 3
    ja bad_type
    ret

bad_type:
    mov edx, OFFSET errBadType
    call WriteString
    call Crlf
    jmp type_prompt
GetBlurType ENDP

; =============================================================================
; GetBlurLevel: strength level puch k radius return krta h
; Box: 1->1, 2->2, 3->4  |  Motion: 1->3, 2->7, 3->15
; Return: EAX = radius
; =============================================================================
GetBlurLevel PROC USES edx,
    bType:DWORD

    mov edx, OFFSET menuBlurTitle
    call WriteString
    call Crlf

    cmp bType, 1
    jne show_motion_menu

    mov edx, OFFSET menuBlurOpt1
    call WriteString
    call Crlf
    mov edx, OFFSET menuBlurOpt2
    call WriteString
    call Crlf
    mov edx, OFFSET menuBlurOpt3
    call WriteString
    call Crlf
    jmp level_prompt

show_motion_menu:
    mov edx, OFFSET menuMotOpt1
    call WriteString
    call Crlf
    mov edx, OFFSET menuMotOpt2
    call WriteString
    call Crlf
    mov edx, OFFSET menuMotOpt3
    call WriteString
    call Crlf

level_prompt:
    mov edx, OFFSET promptBlurLvl
    call WriteString
    call ReadDec
    jc bad_level

    cmp eax, 1
    je pick_1
    cmp eax, 2
    je pick_2
    cmp eax, 3
    je pick_3

bad_level:
    mov edx, OFFSET errBadLevel
    call WriteString
    call Crlf
    jmp level_prompt

pick_1:
    cmp bType, 1
    je ret_box_1
    mov eax, 3                          ; motion level 1 = radius 3 (7 pixels)
    ret
ret_box_1:
    mov eax, 1                          ; box level 1 = radius 1 (3x3)
    ret

pick_2:
    cmp bType, 1
    je ret_box_2
    mov eax, 7                          ; motion level 2 = radius 7 (15 pixels)
    ret
ret_box_2:
    mov eax, 2                          ; box level 2 = radius 2 (5x5)
    ret

pick_3:
    cmp bType, 1
    je ret_box_3
    mov eax, 15                         ; motion level 3 = radius 15 (31 pixels)
    ret
ret_box_3:
    mov eax, 4                          ; box level 3 = radius 4 (9x9)
    ret
GetBlurLevel ENDP

; =============================================================================
; GetRegionInput: poori image (default) ya custom rectangle x1,y1,x2,y2 leta h
; Registers: sab USES se save rehte hain
; =============================================================================
GetRegionInput PROC USES eax ecx edx esi,
    pX1:PTR DWORD,
    pY1:PTR DWORD,
    pX2:PTR DWORD,
    pY2:PTR DWORD

    LOCAL choiceBuf[16]:BYTE
    LOCAL vx1:DWORD, vy1:DWORD, vx2:DWORD, vy2:DWORD

    mov edx, OFFSET menuRegTitle
    call WriteString
    call Crlf
    mov edx, OFFSET menuRegOpt1
    call WriteString
    call Crlf
    mov edx, OFFSET menuRegOpt2
    call WriteString
    call Crlf

reg_menu_loop:
    mov edx, OFFSET promptRegChoice
    call WriteString

    lea edx, choiceBuf
    mov ecx, SIZEOF choiceBuf
    call ReadString                     ; ReadString isliye taake sirf Enter pe default=1 chale

    test eax, eax
    jz use_whole

    cmp eax, 1
    jne bad_reg_choice

    lea esi, choiceBuf
    mov al, [esi]
    cmp al, '1'
    je use_whole
    cmp al, '2'
    je use_custom

bad_reg_choice:
    mov edx, OFFSET errBadRegChoice
    call WriteString
    call Crlf
    jmp reg_menu_loop

use_whole:
    ; poori image: (0,0) se (width-1, height-1)
    mov vx1, 0
    mov vy1, 0
    mov eax, imgWidth
    dec eax
    mov vx2, eax
    mov eax, imgHeight
    dec eax
    mov vy2, eax
    jmp store_bounds

use_custom:
    call Crlf
    mov edx, OFFSET msgCoordNote
    call WriteString
    call Crlf

    mov edx, OFFSET msgValidX
    call WriteString
    mov eax, imgWidth
    dec eax
    INVOKE PrintDec, eax
    mov edx, OFFSET msgValidY
    call WriteString
    mov eax, imgHeight
    dec eax
    INVOKE PrintDec, eax
    call Crlf

ask_x1:
    mov edx, OFFSET promptX1
    call WriteString
    call ReadDec
    jc err_x1
    cmp eax, imgWidth                   ; 0 <= x1 < width check
    jae err_x1
    mov vx1, eax
    jmp ask_y1
err_x1:
    mov edx, OFFSET errBadCoordX
    call WriteString
    call Crlf
    jmp ask_x1

ask_y1:
    mov edx, OFFSET promptY1
    call WriteString
    call ReadDec
    jc err_y1
    cmp eax, imgHeight                  ; 0 <= y1 < height check
    jae err_y1
    mov vy1, eax
    jmp ask_x2
err_y1:
    mov edx, OFFSET errBadCoordY
    call WriteString
    call Crlf
    jmp ask_y1

ask_x2:
    mov edx, OFFSET promptX2
    call WriteString
    call ReadDec
    jc err_x2
    cmp eax, vx1                        ; x2 >= x1 hona chahiye
    jb err_x2
    cmp eax, imgWidth
    jae err_x2
    mov vx2, eax
    jmp ask_y2
err_x2:
    mov edx, OFFSET errBadOrderX
    call WriteString
    call Crlf
    jmp ask_x2

ask_y2:
    mov edx, OFFSET promptY2
    call WriteString
    call ReadDec
    jc err_y2
    cmp eax, vy1                        ; y2 >= y1 hona chahiye
    jb err_y2
    cmp eax, imgHeight
    jae err_y2
    mov vy2, eax
    jmp store_bounds
err_y2:
    mov edx, OFFSET errBadOrderY
    call WriteString
    call Crlf
    jmp ask_y2

store_bounds:
    mov esi, pX1
    mov eax, vx1
    mov [esi], eax

    mov esi, pY1
    mov eax, vy1
    mov [esi], eax

    mov esi, pX2
    mov eax, vx2
    mov [esi], eax

    mov esi, pY2
    mov eax, vy2
    mov [esi], eax
    ret
GetRegionInput ENDP

; =============================================================================
; CopyBuffer: srcBuffer se dstBuffer me nBytes copy krta h
; =============================================================================
CopyBuffer PROC USES ecx esi edi,
    pSrc:PTR BYTE,
    pDst:PTR BYTE,
    nBytes:DWORD

    cld                                 ; DF=0 matlab aage ki taraf copy (ESI++, EDI++)
    mov esi, pSrc
    mov edi, pDst
    mov ecx, nBytes
    rep movsb                           ; ECX dafa byte copy
    ret
CopyBuffer ENDP

; =============================================================================
; GetPixelAddr: pixel (x, y) ka memory address nikalta h
; Return: EAX = pixel ke Blue byte ka address ([EAX]=B, [EAX+1]=G, [EAX+2]=R)
; =============================================================================
GetPixelAddr PROC USES edx,
    pBuf:PTR BYTE,
    x:DWORD,
    y:DWORD

    ; BMP rows ulta (bottom-up) hoti hain, isliye y=0 ko last row pe map kia
    mov eax, imgHeight
    dec eax
    sub eax, y

    mul rowSize                         ; padded rowSize use kia taake padding skip ho
    add eax, pixelOffset                ; header ke baad se offset

    mov edx, x
    lea edx, [edx + edx*2]              ; x * 3 (ek pixel = 3 bytes BGR)
    add eax, edx
    add eax, pBuf
    ret
GetPixelAddr ENDP

; =============================================================================
; BoxBlur: ek hi function box blur aur motion blur dono handle krta h
; pSrc se read krta h, pDst me write krta h; sirf [x1..x2, y1..y2] change hota h
; =============================================================================
BoxBlur PROC USES eax ebx ecx edx esi edi,
    pSrc:PTR BYTE,
    pDst:PTR BYTE,
    radiusX:DWORD,
    radiusY:DWORD,
    x1:DWORD,
    y1:DWORD,
    x2:DWORD,
    y2:DWORD

    LOCAL x:DWORD, y:DWORD
    LOCAL negRadX:SDWORD, posRadX:SDWORD
    LOCAL negRadY:SDWORD, posRadY:SDWORD
    LOCAL offX:SDWORD, offY:SDWORD
    LOCAL nx:DWORD, ny:DWORD
    LOCAL sumB:DWORD, sumG:DWORD, sumR:DWORD, count:DWORD

    ; -radiusX se +radiusX bounds bnaye (motion Y me dono 0 honge)
    mov eax, radiusX
    mov posRadX, eax
    neg eax                             ; 2's complement se negative radius
    mov negRadX, eax

    ; -radiusY se +radiusY bounds bnaye (motion X me dono 0 honge)
    mov eax, radiusY
    mov posRadY, eax
    neg eax
    mov negRadY, eax

    mov eax, y1
    mov y, eax
row_loop:
    mov eax, y
    cmp eax, y2                         ; ja (>) use kia taake y2 bhi include ho
    ja blur_done

    mov eax, x1
    mov x, eax
col_loop:
    mov eax, x
    cmp eax, x2
    ja next_row

    mov sumB, 0
    mov sumG, 0
    mov sumR, 0
    mov count, 0

    mov eax, negRadY
    mov offY, eax
nb_y_loop:
    mov eax, offY
    cmp eax, posRadY                    ; signed jg: agar radiusY=0 ho to offY=0 ek bar zaroor chale
    jg nb_done

    mov eax, y
    add eax, offY                       ; ny = y + offY
    cmp eax, 0
    jl nb_next_y                        ; signed jl: image k upar se bahar ho to skip
    cmp eax, imgHeight
    jge nb_next_y                       ; image k neeche se bahar ho to skip
    mov ny, eax

    mov eax, negRadX
    mov offX, eax
nb_x_loop:
    mov eax, offX
    cmp eax, posRadX
    jg nb_next_y

    mov eax, x
    add eax, offX                       ; nx = x + offX
    cmp eax, 0
    jl nb_next_x                        ; left edge se bahar ho to skip
    cmp eax, imgWidth
    jge nb_next_x                       ; right edge se bahar ho to skip
    mov nx, eax

    INVOKE GetPixelAddr, pSrc, nx, ny
    mov esi, eax

    ; har byte ko movzx se 32-bit bnaya taake sum me overflow ya sign issue na aye
    movzx eax, BYTE PTR [esi]           ; Blue
    add sumB, eax
    movzx eax, BYTE PTR [esi + 1]       ; Green
    add sumG, eax
    movzx eax, BYTE PTR [esi + 2]       ; Red
    add sumR, eax
    inc count                           ; jitne valid neighbors mile unka count

nb_next_x:
    inc offX
    jmp nb_x_loop

nb_next_y:
    inc offY
    jmp nb_y_loop

nb_done:
    INVOKE GetPixelAddr, pDst, x, y
    mov edi, eax
    mov ebx, count                      ; edge pixels pe count < total window hoga

    mov eax, sumB
    xor edx, edx                        ; 32-bit unsigned div se pehle EDX zero krna zaroori h
    div ebx
    mov BYTE PTR [edi], al

    mov eax, sumG
    xor edx, edx
    div ebx
    mov BYTE PTR [edi + 1], al

    mov eax, sumR
    xor edx, edx
    div ebx
    mov BYTE PTR [edi + 2], al

    inc x
    jmp col_loop

next_row:
    inc y
    jmp row_loop

blur_done:
    ret
BoxBlur ENDP

; =============================================================================
; SaveBMP: output file create krke dstBuffer likhta h aur close krta h
; Return: EAX = 1 (ok), 0 (error)
; =============================================================================
SaveBMP PROC USES ebx ecx edx,
    pFilename:PTR BYTE,
    pBuf:PTR BYTE,
    nBytes:DWORD

    LOCAL fileHandle:DWORD

    mov edx, pFilename
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je err_create
    mov fileHandle, eax

    mov eax, fileHandle
    mov edx, pBuf
    mov ecx, nBytes
    call WriteToFile                    ; CF=1 matlab write error
    jc err_write_close
    cmp eax, nBytes                     ; check kro k poore bytes likhe gye
    jne err_write_close

    mov eax, fileHandle
    call CloseFile

    mov eax, 1
    ret

err_create:
    mov edx, OFFSET errCreateFile
    call WriteString
    call Crlf
    xor eax, eax
    ret

err_write_close:
    mov eax, fileHandle
    call CloseFile
    mov edx, OFFSET errWriteFile
    call WriteString
    call Crlf
    xor eax, eax
    ret
SaveBMP ENDP

; =============================================================================
; PrintDec: EAX ki value ko 10 se divide krke ASCII digits me print krta h
; =============================================================================
PrintDec PROC USES eax ebx ecx edx esi,
    val:DWORD

    LOCAL numBuf[12]:BYTE

    lea esi, numBuf
    add esi, 11                         ; buffer k end se ulta digits likhna start
    mov BYTE PTR [esi], 0               ; string end pe null terminator

    mov eax, val
    mov ebx, 10

digit_loop:
    dec esi
    xor edx, edx
    div ebx                             ; EDX me remainder (0..9) aayega
    add dl, '0'                         ; digit ko ASCII char bnaya
    mov [esi], dl
    test eax, eax
    jnz digit_loop

    mov edx, esi
    call WriteString
    ret
PrintDec ENDP

END main