INCLUDE Irvine32.inc

.386
.model flat, stdcall
.stack 4096

.data

; words (same length for simplicity)
word0 BYTE "stack", 0
word1 BYTE "crash", 0
word2 BYTE "logic", 0

wordIndex   DWORD 0
theWord     DWORD ?

blanks      BYTE "_ _ _ _ _", 0
blankReset  BYTE "_ _ _ _ _", 0

wrongCount  DWORD 0
riggedDone  BYTE 0
guessChar   BYTE 0

; UI
titleMsg    BYTE "=== TOXIC HANGMAN ===", 0Dh, 0Ah, 0
wordLabel   BYTE "Word:  ", 0
guessPrompt BYTE "Guess a letter: ", 0
wrongMsg    BYTE "Wrong! Strikes: ", 0
loseMsg     BYTE "YOU LOSE.", 0Dh, 0Ah, 0
winMsg      BYTE "YOU WIN. Somehow.", 0Dh, 0Ah, 0
rigMsg      BYTE "Correct... actually no. The system lagged.", 0Dh, 0Ah, 0
playAgainMsg BYTE "Play again? (y/n): ", 0

; flood effect message shown after winning
virusMsg BYTE "CONGRATULATIONS YOU WIN A VIRUS", 0Dh, 0Ah, 0

; hangman drawing stages
stage0 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah,"     |",0Dh,0Ah,"     |",0Dh,0Ah,"     |",0Dh,0Ah,"=====",0Dh,0Ah,0
stage1 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah," O   |",0Dh,0Ah,"     |",0Dh,0Ah,"     |",0Dh,0Ah,"=====",0Dh,0Ah,0
stage2 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah," O   |",0Dh,0Ah," |   |",0Dh,0Ah,"     |",0Dh,0Ah,"=====",0Dh,0Ah,0
stage3 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah," O   |",0Dh,0Ah,"/|   |",0Dh,0Ah,"     |",0Dh,0Ah,"=====",0Dh,0Ah,0
stage4 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah," O   |",0Dh,0Ah,"/|\  |",0Dh,0Ah,"     |",0Dh,0Ah,"=====",0Dh,0Ah,0
stage5 BYTE " +---+",0Dh,0Ah," |   |",0Dh,0Ah," O   |",0Dh,0Ah,"/|\  |",0Dh,0Ah,"/ \  |",0Dh,0Ah,"=====",0Dh,0Ah,0

stageTable DWORD OFFSET stage0, OFFSET stage1, OFFSET stage2,
                 OFFSET stage3, OFFSET stage4, OFFSET stage5

; roast messages
roast0 BYTE "Incredible. A new low.", 0Dh,0Ah,0
roast1 BYTE "Even autocomplete weeps for you.", 0Dh,0Ah,0
roast2 BYTE "My grandma guesses better.", 0Dh,0Ah,0
roast3 BYTE "Are you even trying?", 0Dh,0Ah,0
roast4 BYTE "Tragic. Absolutely tragic.", 0Dh,0Ah,0

roastTable DWORD OFFSET roast0, OFFSET roast1, OFFSET roast2,
                 OFFSET roast3, OFFSET roast4

.code
main PROC

    call SelectWord
    mov  edx, OFFSET titleMsg
    call WriteString

gameLoop:
    call Crlf

    ; draw hangman
    mov  eax, wrongCount
    mov  esi, OFFSET stageTable
    mov  edx, [esi + eax*4]
    call WriteString

    ; show word
    mov  edx, OFFSET wordLabel
    call WriteString
    mov  edx, OFFSET blanks
    call WriteString
    call Crlf

    ; win/lose checks
    call CheckWin
    cmp  eax, 1
    je   doWin

    cmp  wrongCount, 5
    jge  doLose

    ; input
    mov  edx, OFFSET guessPrompt
    call WriteString
    call ReadChar
    call Crlf

    ; normalize to lowercase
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

    ; rigged first correct guess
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

    ; roast
    mov  eax, wrongCount
    dec  eax
    cmp  eax, 4
    jg   skipRoast
    mov  esi, OFFSET roastTable
    mov  edx, [esi + eax*4]
    call WriteString

skipRoast:
    jmp  gameLoop

; ===== WIN / LOSE WITH EXIT OPTION =====

doWin:
    mov  edx, OFFSET winMsg
    call WriteString

    ; blinking black/white flood effect after winning
    call VirusFlood

    call AskReplay
    cmp  al, 'y'
    je   continueGame

    exit

continueGame:
    call NextWord
    jmp  gameLoop

doLose:
    mov  edx, OFFSET loseMsg
    call WriteString

    call AskReplay
    cmp  al, 'y'
    je   continueGame2

    exit

continueGame2:
    call NextWord
    jmp  gameLoop

main ENDP

; =========================
; Select word based on index
SelectWord PROC
    cmp  wordIndex, 0
    je   w0
    cmp  wordIndex, 1
    je   w1
    jmp  w2
w0: mov  theWord, OFFSET word0
    ret
w1: mov  theWord, OFFSET word1
    ret
w2: mov  theWord, OFFSET word2
    ret
SelectWord ENDP

; =========================
; Move to next word + reset
NextWord PROC
    inc  wordIndex
    cmp  wordIndex, 3
    jl   ok
    mov  wordIndex, 0
ok:
    mov  wrongCount, 0
    mov  riggedDone, 0

    ; reset blanks
    mov  esi, OFFSET blankReset
    mov  edi, OFFSET blanks
    mov  ecx, 10
    rep  movsb

    call SelectWord
    ret
NextWord ENDP

; =========================
; Ask if user wants to replay
AskReplay PROC
    mov  edx, OFFSET playAgainMsg
    call WriteString
    call ReadChar
    call Crlf

    ; normalize
    cmp  al, 'A'
    jl   doneAR
    cmp  al, 'Z'
    jg   doneAR
    add  al, 20h
doneAR:
    ret
AskReplay ENDP

; =========================
; Blinking flood effect after winning
VirusFlood PROC
    mov  ecx, 80

floodLoop:
    push ecx

    ; alternate between black and white text
    mov  eax, ecx
    and  eax, 1
    cmp  eax, 0
    je   whiteText

blackText:
    mov  eax, 00h
    call SetTextColor
    jmp  printVirus

whiteText:
    mov  eax, 0Fh
    call SetTextColor

printVirus:
    mov  edx, OFFSET virusMsg
    call WriteString

    mov  eax, 45
    call Delay

    pop  ecx
    loop floodLoop

    ; reset text color back to white
    mov  eax, 0Fh
    call SetTextColor
    call Crlf
    ret
VirusFlood ENDP

; =========================
; Check guess vs word
ProcessGuess PROC
    mov  esi, theWord
    mov  bl, guessChar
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

; =========================
; Undo fake correct guess
UndoGuess PROC
    mov  bl, guessChar
    mov  edi, 0
undoLoop:
    cmp  edi, 5
    jge  doneU
    mov  eax, edi
    shl  eax, 1
    mov  al, BYTE PTR blanks[eax]
    cmp  al, bl
    jne  skip
    mov  eax, edi
    shl  eax, 1
    mov  BYTE PTR blanks[eax], '_'
skip:
    inc  edi
    jmp  undoLoop
doneU:
    ret
UndoGuess ENDP

; =========================
; Win check
CheckWin PROC
    mov  edi, 0
cwLoop:
    cmp  edi, 5
    jge  yes
    mov  eax, edi
    shl  eax, 1
    mov  al, BYTE PTR blanks[eax]
    cmp  al, '_'
    je   no
    inc  edi
    jmp  cwLoop
yes:
    mov  eax, 1
    ret
no:
    mov  eax, 0
    ret
CheckWin ENDP

END main