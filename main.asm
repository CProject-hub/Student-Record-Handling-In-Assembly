
INCLUDE Irvine32.inc

; ==========================================
; STUDENT RECORD MANAGEMENT SYSTEM
; MASM 32-bit + Irvine32
; ==========================================

MAX_STUDENTS = 20
RECORD_SIZE = 40

.data

; ---------- Login information ----------

correctUser BYTE "admin", 0
correctPass BYTE "1234", 0

userInput BYTE 30 DUP(0)
passInput BYTE 30 DUP(0)

loginMsg BYTE "STUDENT RECORD MANAGEMENT SYSTEM", 0
userMsg BYTE "Enter username: ", 0
passMsg BYTE "Enter password: ", 0
wrongMsg BYTE "Incorrect username or password!", 0
welcomeMsg BYTE "Login successful!", 0

; ---------- Student records ----------

; Each record:
; 4 bytes  = Student ID
; 32 bytes = Student name
; 4 bytes  = Marks

students BYTE MAX_STUDENTS * RECORD_SIZE DUP(0)

studentCount DWORD 0

studentID DWORD ?
studentMarks DWORD ?

; ---------- Menu messages ----------

menuMsg BYTE 0Dh, 0Ah,
        "========== MAIN MENU ==========", 0Dh, 0Ah,
        "1. Add Student", 0Dh, 0Ah,
        "2. View All Students", 0Dh, 0Ah,
        "3. Search Student", 0Dh, 0Ah,
        "4. Sort Students by ID", 0Dh, 0Ah,
        "5. Save Records", 0Dh, 0Ah,
        "6. Exit", 0Dh, 0Ah,
        "Enter your choice: ", 0

addMsg BYTE 0Dh, 0Ah, "ADD STUDENT", 0
idMsg BYTE "Enter Student ID: ", 0
nameMsg BYTE "Enter Student Name: ", 0
marksMsg BYTE "Enter Student Marks: ", 0

successMsg BYTE "Student record added successfully!", 0
fullMsg BYTE "Student storage is full!", 0

viewMsg BYTE 0Dh, 0Ah, "STUDENT RECORDS", 0
noRecordMsg BYTE "No student records found.", 0

searchMsg BYTE 0Dh, 0Ah, "Enter Student ID to search: ", 0
foundMsg BYTE "Student found!", 0
notFoundMsg BYTE "Student not found!", 0

sortMsg BYTE "Records sorted by Student ID.", 0

saveMsg BYTE "Records saved successfully!", 0
saveErrorMsg BYTE "Unable to save records!", 0
loadErrorMsg BYTE "Unable to load records!", 0

exitMsg BYTE "Program closed.", 0

idLabel BYTE "Student ID: ", 0
nameLabel BYTE "Student Name: ", 0
marksLabel BYTE "Student Marks: ", 0

; ---------- File information ----------

fileName BYTE "students.txt", 0
fileHandle DWORD ?
bytesRead DWORD ?

; ---------- Loop variables ----------

menuChoice DWORD ?
viewIndex DWORD ?
searchIndex DWORD ?
sortI DWORD ?
sortJ DWORD ?

.code

main PROC

    ; Display program title
    mov edx, OFFSET loginMsg
    call WriteString
    call Crlf

    ; Login
    call LoginSystem

    ; Load previously saved records
    call LoadRecords

MainMenu:

    ; Display menu
    mov edx, OFFSET menuMsg
    call WriteString

    call ReadInt
    mov menuChoice, eax

    ; Check selected option
    cmp menuChoice, 1
    je AddOption

    cmp menuChoice, 2
    je ViewOption

    cmp menuChoice, 3
    je SearchOption

    cmp menuChoice, 4
    je SortOption

    cmp menuChoice, 5
    je SaveOption

    cmp menuChoice, 6
    je ExitOption

    jmp MainMenu


; ==========================================
; MENU OPTIONS
; ==========================================

AddOption:

    call AddStudent
    jmp MainMenu


ViewOption:

    call ViewStudents
    jmp MainMenu


SearchOption:

    call SearchStudent
    jmp MainMenu


SortOption:

    call SortStudents

    mov edx, OFFSET sortMsg
    call WriteString
    call Crlf

    jmp MainMenu


SaveOption:

    call SaveRecords
    jmp MainMenu


ExitOption:

    ; Save records before closing
    call SaveRecords

    mov edx, OFFSET exitMsg
    call WriteString
    call Crlf

    exit

main ENDP


; ==========================================
; PROCEDURE 1: LOGIN SYSTEM
; ==========================================

LoginSystem PROC

    mov edx, OFFSET userMsg
    call WriteString

    mov edx, OFFSET userInput
    mov ecx, 29
    call ReadString

    mov edx, OFFSET passMsg
    call WriteString

    mov edx, OFFSET passInput
    mov ecx, 29
    call ReadString

    ; Compare entered username
    mov esi, OFFSET userInput
    mov edi, OFFSET correctUser

    call CompareText

    cmp eax, 0
    jne LoginFailed

    ; Compare entered password
    mov esi, OFFSET passInput
    mov edi, OFFSET correctPass

    call CompareText

    cmp eax, 0
    jne LoginFailed

    ; Both username and password are correct
    mov edx, OFFSET welcomeMsg
    call WriteString
    call Crlf

    ret


LoginFailed:

    mov edx, OFFSET wrongMsg
    call WriteString
    call Crlf

    ; Stop the program if login fails
    exit

LoginSystem ENDP


; ==========================================
; PROCEDURE 2: COMPARE TWO STRINGS
; ==========================================

CompareText PROC

CompareLoop:

    ; Compare current characters
    mov al, [esi]
    cmp al, [edi]

    jne TextNotEqual

    ; Both strings ended
    cmp al, 0
    je TextEqual

    ; Move to next characters
    inc esi
    inc edi

    jmp CompareLoop


TextEqual:

    mov eax, 0
    ret


TextNotEqual:

    mov eax, 1
    ret

CompareText ENDP


; ==========================================
; PROCEDURE 3: ADD STUDENT
; ==========================================

AddStudent PROC

    ; Check whether storage is full
    mov eax, studentCount
    cmp eax, MAX_STUDENTS
    jae StorageFull

    mov edx, OFFSET addMsg
    call WriteString
    call Crlf

    ; Calculate address of next student record
    mov eax, studentCount
    imul eax, RECORD_SIZE

    mov esi, OFFSET students
    add esi, eax

    ; Enter student ID
    mov edx, OFFSET idMsg
    call WriteString

    call ReadInt

    ; Store ID at beginning of record
    mov [esi], eax

    ; Enter student name
    mov edx, OFFSET nameMsg
    call WriteString

    ; Name starts 4 bytes after record beginning
    lea edx, [esi + 4]

    mov ecx, 30
    call ReadString

    ; Enter student marks
    mov edx, OFFSET marksMsg
    call WriteString

    call ReadInt

    ; Marks are stored at offset 36
    mov [esi + 36], eax

    ; Increase total student count
    inc studentCount

    mov edx, OFFSET successMsg
    call WriteString
    call Crlf

    ret


StorageFull:

    mov edx, OFFSET fullMsg
    call WriteString
    call Crlf

    ret

AddStudent ENDP


; ==========================================
; PROCEDURE 4: VIEW ALL STUDENTS
; ==========================================

ViewStudents PROC

    ; Check if there are records
    cmp studentCount, 0
    je NoRecords

    mov edx, OFFSET viewMsg
    call WriteString
    call Crlf

    mov viewIndex, 0


ViewLoop:

    ; Check whether all records were displayed
    mov eax, viewIndex
    cmp eax, studentCount
    jae ViewFinished

    ; Calculate address of current record
    mov eax, viewIndex
    imul eax, RECORD_SIZE

    mov esi, OFFSET students
    add esi, eax

    ; Display student ID
    mov edx, OFFSET idLabel
    call WriteString

    mov eax, [esi]
    call WriteInt
    call Crlf

    ; Display student name
    mov edx, OFFSET nameLabel
    call WriteString

    lea edx, [esi + 4]
    call WriteString
    call Crlf

    ; Display student marks
    mov edx, OFFSET marksLabel
    call WriteString

    mov eax, [esi + 36]
    call WriteInt
    call Crlf

    call Crlf

    ; Move to next record
    inc viewIndex

    jmp ViewLoop


ViewFinished:

    ret


NoRecords:

    mov edx, OFFSET noRecordMsg
    call WriteString
    call Crlf

    ret

ViewStudents ENDP


; ==========================================
; PROCEDURE 5: SEARCH STUDENT BY ID
; ==========================================

SearchStudent PROC

    ; Ask for student ID
    mov edx, OFFSET searchMsg
    call WriteString

    call ReadInt
    mov studentID, eax

    mov searchIndex, 0


SearchLoop:

    ; Check whether all records were searched
    mov eax, searchIndex
    cmp eax, studentCount
    jae StudentNotFound

    ; Calculate current record address
    mov eax, searchIndex
    imul eax, RECORD_SIZE

    mov esi, OFFSET students
    add esi, eax

    ; Compare stored ID with entered ID
    mov eax, [esi]
    cmp eax, studentID
    je StudentFound

    inc searchIndex

    jmp SearchLoop


StudentFound:

    mov edx, OFFSET foundMsg
    call WriteString
    call Crlf

    ; Display student ID
    mov edx, OFFSET idLabel
    call WriteString

    mov eax, [esi]
    call WriteInt
    call Crlf

    ; Display student name
    mov edx, OFFSET nameLabel
    call WriteString

    lea edx, [esi + 4]
    call WriteString
    call Crlf

    ; Display student marks
    mov edx, OFFSET marksLabel
    call WriteString

    mov eax, [esi + 36]
    call WriteInt
    call Crlf

    ret


StudentNotFound:

    mov edx, OFFSET notFoundMsg
    call WriteString
    call Crlf

    ret

SearchStudent ENDP


; ==========================================
; PROCEDURE 6: SORT STUDENTS BY ID
; BUBBLE SORT
; ==========================================

SortStudents PROC

    ; Fewer than two records need no sorting
    cmp studentCount, 2
    jb SortFinished

    mov sortI, 0


OuterLoop:

    ; Outer loop runs count - 1 times
    mov eax, studentCount
    dec eax

    cmp sortI, eax
    jae SortFinished

    mov sortJ, 0


InnerLoop:

    ; Calculate number of comparisons
    mov eax, studentCount
    sub eax, sortI
    dec eax

    cmp sortJ, eax
    jae NextOuter

    ; Calculate address of first record
    mov eax, sortJ
    imul eax, RECORD_SIZE

    mov esi, OFFSET students
    add esi, eax

    ; Calculate address of second record
    mov eax, sortJ
    inc eax
    imul eax, RECORD_SIZE

    mov edi, OFFSET students
    add edi, eax

    ; Compare student IDs
    mov eax, [esi]
    cmp eax, [edi]

    ; If first ID is smaller or equal, no swap
    jbe NoSwap

    ; Swap the complete 40-byte records
    ; Each record contains 10 DWORD values

    mov ecx, 10


SwapLoop:

    mov eax, [esi]
    mov ebx, [edi]

    mov [esi], ebx
    mov [edi], eax

    add esi, 4
    add edi, 4

    loop SwapLoop


NoSwap:

    inc sortJ
    jmp InnerLoop


NextOuter:

    inc sortI
    jmp OuterLoop


SortFinished:

    ret

SortStudents ENDP


; ==========================================
; PROCEDURE 7: SAVE RECORDS TO FILE
; ==========================================

SaveRecords PROC

    ; Create or overwrite the data file
    mov edx, OFFSET fileName
    call CreateOutputFile

    ; Check whether file creation failed
    cmp eax, INVALID_HANDLE_VALUE
    je SaveFailed

    mov fileHandle, eax

    ; Calculate total bytes to save
    mov ecx, studentCount
    imul ecx, RECORD_SIZE

    ; Skip writing if there are no records
    cmp ecx, 0
    je CloseSavedFile

    ; Write all student records
    mov eax, fileHandle
    mov edx, OFFSET students

    call WriteToFile


CloseSavedFile:

    ; Close the file
    mov eax, fileHandle
    call CloseFile

    mov edx, OFFSET saveMsg
    call WriteString
    call Crlf

    ret


SaveFailed:

    mov edx, OFFSET saveErrorMsg
    call WriteString
    call Crlf

    ret

SaveRecords ENDP


; ==========================================
; PROCEDURE 8: LOAD RECORDS FROM FILE
; ==========================================

LoadRecords PROC

    ; Open existing data file
    mov edx, OFFSET fileName
    call OpenInputFile

    ; If file does not exist, start with zero records
    cmp eax, INVALID_HANDLE_VALUE
    je NoSavedFile

    mov fileHandle, eax

    ; Read file into student array
    mov eax, fileHandle
    mov edx, OFFSET students

    mov ecx, MAX_STUDENTS * RECORD_SIZE

    call ReadFromFile

    ; EAX contains the number of bytes read
    mov bytesRead, eax

    ; Close the file
    mov eax, fileHandle
    call CloseFile

    ; Calculate how many complete records were read
    mov eax, bytesRead
    xor edx, edx

    mov ebx, RECORD_SIZE
    div ebx

    mov studentCount, eax

    ret


NoSavedFile:

    ; No previous file means an empty student list
    mov studentCount, 0

    ret

LoadRecords ENDP

END main
