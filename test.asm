INCLUDE Irvine32.inc

.data
    titleMsg     BYTE "=== ASM-LUMA: IMAGE MANIPULATOR ===", 0dh, 0ah, 0
    promptFile   BYTE "Enter the name of your BMP file: ", 0
    promptMenu   BYTE "Select a Filter:", 0dh, 0ah
                 BYTE "1. Convert to Grayscale", 0dh, 0ah
                 BYTE "2. Increase Brightness (with clamping)", 0dh, 0ah, 0
    promptChoice BYTE "> ", 0
    promptBright BYTE "Enter brightness amount (1-100): ", 0

    msgHeader    BYTE "[+] Reading 54-byte BMP header...", 0dh, 0ah, 0
    msgLoad      BYTE "[+] Loading pixel array into memory...", 0dh, 0ah, 0
    msgProcess   BYTE "[+] Applying selected filter...", 0dh, 0ah, 0
    msgWrite     BYTE "[+] Writing modified bytes to disk...", 0dh, 0ah, 0
    msgDone      BYTE "Processing Complete! Image saved as 'output.bmp'.", 0dh, 0ah, 0
    msgError     BYTE "[-] Error opening file. Check the name.", 0dh, 0ah, 0
    msgInvalid   BYTE "[-] Invalid choice. Please enter 1 or 2.", 0dh, 0ah, 0
    msgInvalidBright BYTE "[-] Invalid amount. Brightness must be between 1 and 100.", 0dh, 0ah, 0

    filename     BYTE 256 DUP(0)
    outFilename  BYTE "output.bmp", 0
    userFilter   DWORD ?
    brightAmount DWORD ?

    fileHandleIn  HANDLE ?
    fileHandleOut HANDLE ?
    headerBuffer  BYTE 54 DUP(0)
    imgWidth      DWORD ?
    imgHeight     DWORD ?
    imgDataSize   DWORD ?
    rowPadding    DWORD ?
    rowStride     DWORD ?   ; FIX: store (Width*3 + padding) — full bytes per row

.data?
    MAX_SIZE = 5000000
    pixelBuffer BYTE MAX_SIZE DUP(?)

.code
main PROC
    ; 1. DISPLAY TITLE & GET FILENAME
    mov edx, OFFSET titleMsg
    call WriteString

    mov edx, OFFSET promptFile
    call WriteString
    mov edx, OFFSET filename
    mov ecx, SIZEOF filename
    call ReadString

MenuStart:                      ; <--- CHECKPOINT FOR MENU VALIDATION
    ; 2. DISPLAY MENU & GET CHOICE
    mov edx, OFFSET promptMenu
    call WriteString
    mov edx, OFFSET promptChoice
    call WriteString
    call ReadDec
    mov userFilter, eax

    ; --- MENU VALIDATION LOGIC ---
    cmp eax, 1
    je ValidChoice              ; Escape if 1
    cmp eax, 2
    je ValidChoice              ; Escape if 2

    mov edx, OFFSET msgInvalid  ; Print error if neither
    call WriteString
    jmp MenuStart               ; Jump back to ask again

ValidChoice:
    cmp eax, 2
    jne OpenFileStep            ; Skip brightness prompt if they chose 1

PromptBrightnessStart:          ; <--- CHECKPOINT FOR BRIGHTNESS VALIDATION
    mov edx, OFFSET promptBright
    call WriteString
    call ReadDec

    ; --- BRIGHTNESS BOUNDS LOGIC ---
    cmp eax, 1
    jb InvalidBrightness        ; Jump if Below 1 (catches 0 and negative numbers)
    
    cmp eax, 100
    ja InvalidBrightness        ; Jump if Above 100

    mov brightAmount, eax       ; If it didn't jump, it's safe! Save it.
    jmp OpenFileStep            ; Continue program

InvalidBrightness:
    mov edx, OFFSET msgInvalidBright
    call WriteString
    jmp PromptBrightnessStart   ; Jump back to ask again

OpenFileStep:
    ; 3. OPEN FILE & READ HEADER
    mov edx, OFFSET filename
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je  ErrorHandler
    mov fileHandleIn, eax

    mov edx, OFFSET msgHeader
    call WriteString

    mov eax, fileHandleIn
    mov edx, OFFSET headerBuffer
    mov ecx, 54
    call ReadFromFile

    ; 4. PARSE WIDTH AND HEIGHT
    mov eax, DWORD PTR [headerBuffer + 18]
    mov imgWidth, eax
    mov eax, DWORD PTR [headerBuffer + 22]
    mov imgHeight, eax

    ; 5. CALCULATE ROW PADDING AND STRIDE
    mov eax, imgWidth
    mov ebx, 3
    mul ebx                  
    mov ecx, eax             

    and ecx, 3               
    jz  NoPadding
    mov ebx, 4
    sub ebx, ecx
    mov rowPadding, ebx
    jmp CalcStride
NoPadding:
    mov rowPadding, 0

CalcStride:
    mov eax, imgWidth
    mov ebx, 3
    mul ebx                  
    add eax, rowPadding
    mov rowStride, eax       

    mov eax, rowStride
    mov ebx, imgHeight
    imul eax, ebx            
    mov imgDataSize, eax

LoadPixels:
    ; 6. LOAD PIXELS INTO RAM
    mov edx, OFFSET msgLoad
    call WriteString

    mov eax, fileHandleIn
    mov edx, OFFSET pixelBuffer
    mov ecx, imgDataSize
    call ReadFromFile

    mov eax, fileHandleIn
    call CloseFile

    ; 7. ROUTE TO THE CORRECT FILTER
    mov edx, OFFSET msgProcess
    call WriteString

    cmp userFilter, 1
    jne DoBrightness
    call ProcessGrayscale
    jmp SaveFile

DoBrightness:
    call ProcessBrightness

SaveFile:
    ; 8. WRITE MODIFIED FILE TO DISK
    mov edx, OFFSET msgWrite
    call WriteString

    mov edx, OFFSET outFilename
    call CreateOutputFile
    mov fileHandleOut, eax

    mov eax, fileHandleOut
    mov edx, OFFSET headerBuffer
    mov ecx, 54
    call WriteToFile

    mov eax, fileHandleOut
    mov edx, OFFSET pixelBuffer
    mov ecx, imgDataSize
    call WriteToFile

    mov eax, fileHandleOut
    call CloseFile

    mov edx, OFFSET msgDone
    call WriteString
    jmp QuitProgram

ErrorHandler:
    mov edx, OFFSET msgError
    call WriteString

QuitProgram:
    exit
main ENDP


; ---------------------------------------------------------
; PROCEDURE: ProcessGrayscale
; ---------------------------------------------------------
ProcessGrayscale PROC USES eax ebx ecx edx esi
    mov esi, OFFSET pixelBuffer
    mov ecx, imgHeight

RowLoop_G:
    push ecx
    mov ecx, imgWidth

PixelLoop_G:
    movzx eax, BYTE PTR [esi]       
    movzx ebx, BYTE PTR [esi+1]     
    movzx edx, BYTE PTR [esi+2]     

    add eax, ebx
    add eax, edx
    mov ebx, 3
    xor edx, edx
    div ebx

    mov BYTE PTR [esi],   al
    mov BYTE PTR [esi+1], al
    mov BYTE PTR [esi+2], al

    add esi, 3
    loop PixelLoop_G

    add esi, rowPadding
    pop ecx
    loop RowLoop_G
    ret
ProcessGrayscale ENDP


; ---------------------------------------------------------
; PROCEDURE: ProcessBrightness
; ---------------------------------------------------------
ProcessBrightness PROC USES ecx esi
    mov esi, OFFSET pixelBuffer
    mov ecx, imgHeight

RowLoop_B:
    push ecx
    mov ecx, imgWidth

PixelLoop_B:
    ; --- BLUE ---
    movzx eax, BYTE PTR [esi]
    add eax, brightAmount
    cmp eax, 255
    jbe BlueSafe
    mov eax, 255
BlueSafe:
    mov BYTE PTR [esi], al

    ; --- GREEN ---
    movzx eax, BYTE PTR [esi+1]
    add eax, brightAmount
    cmp eax, 255
    jbe GreenSafe
    mov eax, 255
GreenSafe:
    mov BYTE PTR [esi+1], al

    ; --- RED ---
    movzx eax, BYTE PTR [esi+2]
    add eax, brightAmount
    cmp eax, 255
    jbe RedSafe
    mov eax, 255
RedSafe:
    mov BYTE PTR [esi+2], al

    add esi, 3
    loop PixelLoop_B

    add esi, rowPadding
    pop ecx
    loop RowLoop_B
    ret
ProcessBrightness ENDP

END main