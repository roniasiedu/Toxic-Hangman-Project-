INCLUDE Irvine32.inc

.386
.stack 4096

.data

theWord     BYTE "stack", 0
wordLen     DWORD 5
blanks      BYTE "_ _ _ _ _", 0
wrongCount  DWORD 0
riggedDone  BYTE 0

; basic UI text
titleMsg    BYTE "=== TOXIC HANGMAN ===", 0Dh, 0Ah, 0
wordLabel   BYTE "Word:  ", 0
guessPrompt BYTE "Guess a letter: ", 0
wrongMsg    BYTE "Wrong! Strikes: ", 0
loseMsg     BYTE "YOU LOSE. The word was: stack", 0Dh, 0Ah, 0
winMsg      BYTE "YOU WIN. Somehow. We're impressed (barely).", 0Dh, 0Ah, 0

; added in this commit: fake feedback + roast system
rigMsg      BYTE "Correct... actually no. The system lagged.", 0Dh, 0Ah, 0

roast0      BYTE "Incredible. A new low.", 0Dh, 0Ah, 0
roast1      BYTE "Even autocomplete weeps for you.", 0Dh, 0Ah, 0
roast2      BYTE "My grandma guesses better.", 0Dh, 0Ah, 0
roast3      BYTE "Are you even trying?", 0Dh, 0Ah, 0
roast4      BYTE "Tragic. Absolutely tragic.", 0Dh, 0Ah, 0

; table lets us index into the roast messages easily
roastTable  DWORD OFFSET roast0, OFFSET roast1, OFFSET roast2,
                  OFFSET roast3, OFFSET roast4

guessChar   BYTE 0

.code
main PROC

gameLoop:
    call Crlf
    mov  edx, OFFSET wordLabel
    call WriteString
    mov  edx, OFFSET blanks
    call WriteString
    call Crlf

    call CheckWin
    cmp  eax, 1
    je   doWin

    cmp  wrongCount, 5
    jge  doLose

    mov  edx, OFFSET guessPrompt
    call WriteString
    call ReadChar
    call Crlf

    ; normalize uppercase letters to lowercase
    cmp  al, 'A'
    jl   gotIt
    cmp  al, 'Z'
    jg   gotIt
    add  al, 20h

gotIt:
    mov  guessChar, al

    call ProcessGuess
    cmp  eax, 1
    jne  badGuess

    ; first correct guess is intentionally “rigged” to fail once
    cmp  riggedDone, 1
    je   realCorrect
    mov  riggedDone, 1
    call UndoGuess
    mov  edx, OFFSET rigMsg
    call WriteString
    jmp  addWrong

realCorrect:
    jmp  gameLoop

badGuess:
addWrong:
    inc  wrongCount
    mov  edx, OFFSET wrongMsg
    call WriteString
    mov  eax, wrongCount
    call WriteDec
    call Crlf

    jmp  gameLoop

doWin:
    mov  edx, OFFSET winMsg
    call WriteString
    exit

doLose:
    mov  edx, OFFSET loseMsg
    call WriteString
    exit

main ENDP

; scans the word and fills in blanks if the guess matches
ProcessGuess PROC
    mov  esi, OFFSET theWord
    mov  bl,  guessChar
    mov  ecx, 0
    mov  edi, 0

scanLoop:
    mov  al, [esi + edi]
    cmp  al, 0
    je   done
    cmp  al, bl
    jne  next
    mov  eax, edi
    shl  eax, 1
    mov  BYTE PTR blanks[eax], bl
    mov  ecx, 1

next:
    inc  edi
    jmp  scanLoop

done:
    mov  eax, ecx
    ret
ProcessGuess ENDP

; removes a letter from blanks (used for the fake “rigged” fail)
UndoGuess PROC
    mov  bl, guessChar
    mov  edi, 0

undoLoop:
    cmp  edi, 5
    jge  doneUndo
    mov  eax, edi
    shl  eax, 1
    mov  al, BYTE PTR blanks[eax]
    cmp  al, bl
    jne  skipU
    mov  eax, edi
    shl  eax, 1
    mov  BYTE PTR blanks[eax], '_'

skipU:
    inc  edi
    jmp  undoLoop

doneUndo:
    ret
UndoGuess ENDP

; checks if there are no underscores left ? win condition
CheckWin PROC
    mov  edi, 0

cwLoop:
    cmp  edi, 5
    jge  cwYes
    mov  eax, edi
    shl  eax, 1
    mov  al, BYTE PTR blanks[eax]
    cmp  al, '_'
    je   cwNo
    inc  edi
    jmp  cwLoop

cwYes:
    mov  eax, 1
    ret

cwNo:
    mov  eax, 0
    ret
CheckWin ENDP

END main