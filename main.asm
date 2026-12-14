INCLUDE Irvine32.inc

; ==========================================
; STUDENT RECORD MANAGEMENT SYSTEM
; MASM 32-bit + Irvine32
; ==========================================

MAX_STUDENTS = 200
RECORD_SIZE  = 332
MAX_COURSES  = 6
COURSE_SIZE  = 40          ; name 0, marks 32, grade 36
; Student offsets: ID 0, name 4, semester 36, email 40,
;                  GPA 80, course count 88, courses 92

MAX_ADMINS   = 10          ; additional admins (main admin not counted)
CRED_LEN     = 20          ; 19 characters + null
ADMIN_SIZE   = 40          ; username(20) + password(20)

.data

; ---------- Main admin ----------
correctUser BYTE "admin", 0
correctPass BYTE "1234", 0

userInput BYTE 30 DUP(0)
passInput BYTE 30 DUP(0)
isMainAdmin DWORD 0

; ---------- Additional admins ----------
admins     BYTE MAX_ADMINS * ADMIN_SIZE DUP(0)
adminCount DWORD 0

; ---------- Student records ----------
students     BYTE MAX_STUDENTS * RECORD_SIZE DUP(0)
studentCount DWORD 0
studentID    DWORD ?

; ---------- Messages ----------
loginMsg   BYTE "STUDENT RECORD MANAGEMENT SYSTEM", 0
userMsg    BYTE "Enter username: ", 0
passMsg    BYTE "Enter password: ", 0
wrongMsg   BYTE "Incorrect username or password!", 0
welcomeMsg BYTE "Login successful!", 0

menuMsg BYTE 0Dh, 0Ah,
        "========== MAIN MENU ==========", 0Dh, 0Ah,
        "1. Add Student", 0Dh, 0Ah,
        "2. View All Students", 0Dh, 0Ah,
        "3. Search Student", 0Dh, 0Ah,
        "4. Sort Students by ID", 0Dh, 0Ah,
        "5. Save Records", 0Dh, 0Ah,
        "6. Exit to Login", 0Dh, 0Ah,
        "7. Add Course to Student", 0Dh, 0Ah,
        "8. Update Student Record", 0Dh, 0Ah,
        "9. Delete Student Record", 0Dh, 0Ah, 0
adminOptionMsg BYTE "10. Add Admin Account", 0Dh, 0Ah,
                    "11. View Admin Accounts", 0Dh, 0Ah, 0
quitHintMsg    BYTE "(Username: student = view your record, exit = close)", 0
quitWord       BYTE "exit", 0
studentWord    BYTE "student", 0
updateMenu     BYTE 0Dh, 0Ah, "UPDATE: 1.Name 2.Semester 3.Email 4.GPA", 0Dh, 0Ah,
                    "        5.Course Marks 0.Back", 0Dh, 0Ah,
                    "Enter your choice: ", 0
pickMsg        BYTE "Enter course number: ", 0
dotMsg         BYTE ". ", 0
noCourseMsg    BYTE "This student has no courses.", 0
confirmMsg     BYTE "Enter 1 to delete, any other number to cancel: ", 0
updatedMsg     BYTE "Record updated!", 0
deletedMsg     BYTE "Record deleted!", 0
cancelMsg      BYTE "Delete cancelled.", 0
listTitleMsg   BYTE "ADMIN ACCOUNTS", 0
mainLabel      BYTE "admin (main admin)", 0
courseMsg      BYTE "Enter Course: ", 0
semesterMsg    BYTE "Enter Semester (1-8): ", 0
emailMsg       BYTE "Enter Email: ", 0
gpaMsg         BYTE "Enter GPA (format 0.00 to 4.00): ", 0
invalidMsg     BYTE "Invalid value, try again.", 0
courseLabel    BYTE "Course: ", 0
semesterLabel  BYTE "Semester: ", 0
emailLabel     BYTE "Email: ", 0
gpaLabel       BYTE "GPA: ", 0
gpaInput       BYTE 30 DUP(0)
gradeLabel     BYTE "Grade: ", 0
dupIdMsg       BYTE "That Student ID already exists!", 0
dupCourseMsg   BYTE "This student already has that course!", 0
coursesFullMsg BYTE "Student already has 6 courses!", 0
courseAddedMsg BYTE "Course added!", 0
; University grading scheme: lowest mark for each grade
gradeMins  DWORD 85, 80, 75, 71, 68, 64, 60, 57, 53, 50, 0
gradeNames BYTE "A",0,0,0,  "A-",0,0,  "B+",0,0,  "B",0,0,0
           BYTE "B-",0,0,   "C+",0,0,  "C",0,0,0, "C-",0,0
           BYTE "D+",0,0,   "D",0,0,0, "F",0,0,0
choiceMsg      BYTE "Enter your choice: ", 0

addMsg       BYTE 0Dh, 0Ah, "ADD STUDENT", 0
idMsg        BYTE "Enter Student ID: ", 0
nameMsg      BYTE "Enter Student Name: ", 0
marksMsg     BYTE "Enter Student Marks: ", 0
successMsg   BYTE "Student record added successfully!", 0
fullMsg      BYTE "Student storage is full!", 0
viewMsg      BYTE 0Dh, 0Ah, "STUDENT RECORDS", 0
noRecordMsg  BYTE "No student records found.", 0
searchMsg    BYTE 0Dh, 0Ah, "Enter Student ID to search: ", 0
foundMsg     BYTE "Student found!", 0
notFoundMsg  BYTE "Student not found!", 0
sortMsg      BYTE "Records sorted by Student ID.", 0
saveMsg      BYTE "Records saved successfully!", 0
saveErrorMsg BYTE "Unable to save records!", 0
loadErrorMsg BYTE "A data file is unreadable or damaged. Program closed.", 0
exitMsg      BYTE "Program closed.", 0
idLabel      BYTE "Student ID: ", 0
nameLabel    BYTE "Student Name: ", 0
marksLabel   BYTE "Student Marks: ", 0

newUserMsg    BYTE "New admin username (1-19 characters): ", 0
newPassMsg    BYTE "New admin password (1-19 characters): ", 0
badLengthMsg  BYTE "Must be 1 to 19 characters!", 0
takenMsg      BYTE "That username already exists!", 0
adminFullMsg  BYTE "Admin storage is full!", 0
adminAddedMsg BYTE "Admin account added!", 0

; ---------- Files ----------
fileName   BYTE "students.dat", 0
adminFile  BYTE "admins.dat", 0
fileHandle DWORD ?
bytesRead  DWORD ?
byteTotal  DWORD ?

delTitle BYTE "Confirm Delete", 0
delAsk   BYTE "Delete this record?", 0

.code

main PROC
    call LoadAdmins            ; must happen BEFORE login
    call LoadRecords

LoginScreen:
    mov isMainAdmin, 0         ; drop previous user's rights
    call Crlf
    mov edx, OFFSET loginMsg
    call WriteString
    call Crlf
    call LoginSystem           ; EAX = 1 logged in, 0 quit
    cmp eax, 0
    je CloseProgram
    cmp eax, 2
    je StudentMode

MainMenu:
    call WaitMsg                ; let the user read the last result
    call Clrscr
    mov eax, lightCyan + (black * 16)
    call SetTextColor
    mov edx, OFFSET menuMsg
    call WriteString

    cmp isMainAdmin, 1         ; only main admin sees options 10 and 11
    jne AskChoice
    mov edx, OFFSET adminOptionMsg
    call WriteString


AskChoice:
    mov edx, OFFSET choiceMsg
    call WriteString
    call ReadInt

    cmp eax, 1
    je AddOption
    cmp eax, 2
    je ViewOption
    cmp eax, 3
    je SearchOption
    cmp eax, 4
    je SortOption
    cmp eax, 5
    je SaveOption
    cmp eax, 6
    je ExitOption
    cmp eax, 7
    je CourseOption
    cmp eax, 8
    je UpdateOption
    cmp eax, 9
    je DeleteOption
    cmp eax, 10
    je AdminOption
    cmp eax, 11
    je ListOption
    jmp MainMenu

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

StudentMode:                   ; view only, no menu
    call SearchStudent
    jmp LoginScreen

UpdateOption:
    call UpdateStudent
    jmp MainMenu

DeleteOption:
    call DeleteStudent
    jmp MainMenu

CourseOption:
    call AddCourse
    jmp MainMenu

AdminOption:
    cmp isMainAdmin, 1         ; block typing 10 by other admins
    jne MainMenu
    call AddAdmin
    jmp MainMenu

ListOption:
    cmp isMainAdmin, 1
    jne MainMenu
    call ViewAdmins
    jmp MainMenu

ExitOption:                    ; save, then back to login
    call SaveRecords
    jmp LoginScreen

CloseProgram:
    mov edx, OFFSET exitMsg
    call WriteString
    call Crlf
    exit
main ENDP


; ---------- LOGIN ----------
LoginSystem PROC
LoginStart:
    mov edx, OFFSET quitHintMsg
    call WriteString
    call Crlf
    mov edx, OFFSET userMsg
    call WriteString
    mov edx, OFFSET userInput
    mov ecx, 29
    call ReadString

    mov esi, OFFSET userInput
    mov edi, OFFSET quitWord
    call CompareText
    cmp eax, 0
    je QuitChosen

    mov esi, OFFSET userInput
    mov edi, OFFSET studentWord
    call CompareText
    cmp eax, 0
    je StudentChosen

    mov edx, OFFSET passMsg
    call WriteString
    mov edx, OFFSET passInput
    mov ecx, 29
    call ReadString

    ; Is it the main admin?
    mov esi, OFFSET userInput
    mov edi, OFFSET correctUser
    call CompareText
    cmp eax, 0
    jne CheckOthers

    mov esi, OFFSET passInput
    mov edi, OFFSET correctPass
    call CompareText
    cmp eax, 0
    jne LoginFailed
    mov isMainAdmin, 1
    jmp LoginOK

CheckOthers:
    call FindAdmin             ; EAX = record address or 0
    cmp eax, 0
    je LoginFailed

    mov edi, eax
    add edi, CRED_LEN          ; password follows username
    mov esi, OFFSET passInput
    call CompareText
    cmp eax, 0
    jne LoginFailed

LoginOK:
    mov edx, OFFSET welcomeMsg
    call WriteString
    call Crlf
    mov eax, 1
    ret

StudentChosen:
    mov eax, 2
    ret

QuitChosen:
    mov eax, 0
    ret

LoginFailed:
    mov edx, OFFSET wrongMsg
    call WriteString
    call Crlf
    jmp LoginStart
LoginSystem ENDP


; ---------- COMPARE STRINGS ----------
; ESI, EDI = strings. EAX = 0 if equal, 1 if not.
CompareText PROC
CompareLoop:
    mov al, [esi]
    cmp al, [edi]
    jne TextNotEqual
    cmp al, 0
    je TextEqual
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


; ---------- FIND ADMIN BY USERNAME ----------
; Searches for userInput. EAX = record address or 0.
FindAdmin PROC
    mov ebx, OFFSET admins
    mov ecx, adminCount
    jecxz NotFound

NextAdmin:
    mov esi, OFFSET userInput
    mov edi, ebx
    call CompareText
    cmp eax, 0
    je Found
    add ebx, ADMIN_SIZE
    loop NextAdmin

NotFound:
    mov eax, 0
    ret
Found:
    mov eax, ebx
    ret
FindAdmin ENDP


; ---------- ADD ADMIN ----------
AddAdmin PROC
    cmp adminCount, MAX_ADMINS
    jae AdminsFull

    mov edx, OFFSET newUserMsg
    call WriteString
    mov edx, OFFSET userInput
    mov ecx, 29
    call ReadString            ; EAX = length
    cmp eax, 0
    je BadLength
    cmp eax, CRED_LEN
    jae BadLength

    ; Cannot reuse the main admin's name
    mov esi, OFFSET userInput
    mov edi, OFFSET correctUser
    call CompareText
    cmp eax, 0
    je NameTaken

    mov esi, OFFSET userInput
    mov edi, OFFSET quitWord   ; "exit" is reserved
    call CompareText
    cmp eax, 0
    je NameTaken

    mov esi, OFFSET userInput
    mov edi, OFFSET studentWord    ; reserved
    call CompareText
    cmp eax, 0
    je NameTaken

    call FindAdmin
    cmp eax, 0
    jne NameTaken

    mov edx, OFFSET newPassMsg
    call WriteString
    mov edx, OFFSET passInput
    mov ecx, 29
    call ReadString
    cmp eax, 0
    je BadLength
    cmp eax, CRED_LEN
    jae BadLength

    ; Address of the next free admin record
    mov eax, adminCount
    imul eax, ADMIN_SIZE
    mov ebx, OFFSET admins
    add ebx, eax

    INVOKE Str_copy, OFFSET userInput, ebx
    add ebx, CRED_LEN
    INVOKE Str_copy, OFFSET passInput, ebx

    inc adminCount
    call SaveAdmins            ; EAX = 1 success, 0 failure
    cmp eax, 1
    jne UndoAdd

    mov edx, OFFSET adminAddedMsg
    jmp ShowResult

UndoAdd:
    dec adminCount
    mov edx, OFFSET saveErrorMsg
    jmp ShowResult
AdminsFull:
    mov edx, OFFSET adminFullMsg
    jmp ShowResult
BadLength:
    mov edx, OFFSET badLengthMsg
    jmp ShowResult
NameTaken:
    mov edx, OFFSET takenMsg

ShowResult:
    call WriteString
    call Crlf
    ret
AddAdmin ENDP


; ---------- VIEW ADMINS (usernames only) ----------
ViewAdmins PROC
    call Crlf
    mov edx, OFFSET listTitleMsg
    call WriteString
    call Crlf
    mov edx, OFFSET mainLabel
    call WriteString
    call Crlf

    mov ebx, OFFSET admins
    mov ecx, adminCount
    jecxz ListDone
ListLoop:
    mov edx, ebx
    call WriteString
    call Crlf
    add ebx, ADMIN_SIZE
    loop ListLoop
ListDone:
    ret
ViewAdmins ENDP


; ---------- SAVE ADMINS ----------
; Returns EAX = 1 success, 0 failure
SaveAdmins PROC
    mov eax, adminCount
    imul eax, ADMIN_SIZE
    mov edx, OFFSET adminFile
    mov esi, OFFSET admins
    call SaveFile
    ret
SaveAdmins ENDP


; ---------- LOAD ADMINS ----------
LoadAdmins PROC
    mov edx, OFFSET adminFile
    mov edi, OFFSET admins
    mov ecx, MAX_ADMINS * ADMIN_SIZE
    call LoadFile              ; EAX = bytes read
    xor edx, edx
    mov ebx, ADMIN_SIZE
    div ebx
    cmp edx, 0                 ; partial record = damaged
    jne Damaged
    mov adminCount, eax
    ret
Damaged:
    call DataError
    ret
LoadAdmins ENDP


; ---------- FIND STUDENT ----------
; EAX = ID. Returns EAX = 1 and ESI = record, or EAX = 0
FindStudent PROC
    mov esi, OFFSET students
    mov ecx, studentCount
    jecxz Missing
Look:
    cmp [esi], eax
    je Hit
    add esi, RECORD_SIZE
    dec ecx
    jnz Look
Missing:
    mov eax, 0
    ret
Hit:
    mov eax, 1
    ret
FindStudent ENDP


; ---------- ADD STUDENT (personal details) ----------
AddStudent PROC
    cmp studentCount, MAX_STUDENTS
    jae StorageFull

    mov edx, OFFSET addMsg
    call WriteString
    call Crlf

    mov edx, OFFSET idMsg
    call WriteString
    call ReadInt
    mov studentID, eax
    call FindStudent
    cmp eax, 0
    jne IdTaken

    mov eax, studentCount
    imul eax, RECORD_SIZE
    mov esi, OFFSET students
    add esi, eax
    mov eax, studentID
    mov [esi], eax

    call ReadName
    call ReadSemester
    call ReadEmail
    call ReadGPA
    mov DWORD PTR [esi + 88], 0    ; no courses yet

    inc studentCount
    mov edx, OFFSET successMsg
    jmp ShowAdd

IdTaken:
    mov edx, OFFSET dupIdMsg
    jmp ShowAdd
StorageFull:
    mov edx, OFFSET fullMsg
ShowAdd:
    call WriteString
    call Crlf
    ret
AddStudent ENDP


; ---------- ADD COURSE TO EXISTING STUDENT ----------
AddCourse PROC
    mov edx, OFFSET idMsg
    call WriteString
    call ReadInt
    call FindStudent
    cmp eax, 0
    je NoStudent

    lea edx, [esi + 4]         ; show whose record this is
    call WriteString
    call Crlf

    mov eax, [esi + 88]
    cmp eax, MAX_COURSES
    jae CoursesFull
    imul eax, COURSE_SIZE
    lea edi, [esi + eax + 92]  ; next free course slot

AskName:
    mov edx, OFFSET courseMsg
    call WriteString
    mov edx, edi
    mov ecx, 31
    call ReadString
    cmp eax, 0
    je AskName

    ; Reject a course the student already has
    mov ecx, [esi + 88]
    jecxz AskMarks
    lea ebx, [esi + 92]
CheckDup:
    push esi
    push edi
    mov esi, ebx
    call CompareText
    pop edi
    pop esi
    cmp eax, 0
    je Duplicate
    add ebx, COURSE_SIZE
    dec ecx
    jnz CheckDup

AskMarks:
    call ReadMarks
    inc DWORD PTR [esi + 88]
    mov edx, OFFSET courseAddedMsg
    jmp ShowCourse

NoStudent:
    mov edx, OFFSET notFoundMsg
    jmp ShowCourse
CoursesFull:
    mov edx, OFFSET coursesFullMsg
    jmp ShowCourse
Duplicate:
    mov edx, OFFSET dupCourseMsg
ShowCourse:
    call WriteString
    call Crlf
    ret
AddCourse ENDP


; ---------- ASSIGN LETTER GRADE ----------
; EAX = marks (0-100), EDI = course record
AssignGrade PROC
    push ebx
    mov ebx, 0
FindGrade:
    cmp eax, gradeMins[ebx * 4]
    jge GradeFound
    inc ebx
    cmp ebx, 10                ; index 10 is F
    jb FindGrade
GradeFound:
    mov eax, DWORD PTR gradeNames[ebx * 4]
    mov [edi + 36], eax
    pop ebx
    ret
AssignGrade ENDP


; ---------- INPUT PROCEDURES ----------
; ESI = student record, EDI = course slot
ReadName PROC
AskAgain:
    mov edx, OFFSET nameMsg
    call WriteString
    lea edx, [esi + 4]
    mov ecx, 30
    call ReadString
    cmp eax, 0
    je AskAgain
    ret
ReadName ENDP

ReadSemester PROC
AskAgain:
    mov edx, OFFSET semesterMsg
    call WriteString
    call ReadInt
    cmp eax, 1
    jl Bad
    cmp eax, 8
    jg Bad
    mov [esi + 36], eax
    ret
Bad:
    mov edx, OFFSET invalidMsg
    call WriteString
    call Crlf
    jmp AskAgain
ReadSemester ENDP

ReadEmail PROC
AskAgain:
    mov edx, OFFSET emailMsg
    call WriteString
    lea edx, [esi + 40]
    mov ecx, 39
    call ReadString
    ; Need text, then @, then more text
    lea edi, [esi + 40]
    cmp BYTE PTR [edi], 0
    je Bad
    cmp BYTE PTR [edi], '@'
    je Bad
FindAt:
    inc edi
    cmp BYTE PTR [edi], 0
    je Bad
    cmp BYTE PTR [edi], '@'
    jne FindAt
    cmp BYTE PTR [edi + 1], 0
    je Bad
    ret
Bad:
    mov edx, OFFSET invalidMsg
    call WriteString
    call Crlf
    jmp AskAgain
ReadEmail ENDP

ReadGPA PROC
AskAgain:
    mov edx, OFFSET gpaMsg
    call WriteString
    mov edx, OFFSET gpaInput
    mov ecx, 29
    call ReadString
    cmp eax, 4
    jne Bad
    cmp gpaInput[0], '0'
    jb Bad
    cmp gpaInput[0], '4'
    ja Bad
    cmp gpaInput[1], '.'
    jne Bad
    cmp gpaInput[2], '0'
    jb Bad
    cmp gpaInput[2], '9'
    ja Bad
    cmp gpaInput[3], '0'
    jb Bad
    cmp gpaInput[3], '9'
    ja Bad
    cmp gpaInput[0], '4'       ; 4.00 is the maximum
    jne Good
    cmp gpaInput[2], '0'
    jne Bad
    cmp gpaInput[3], '0'
    jne Bad
Good:
    mov eax, DWORD PTR gpaInput
    mov [esi + 80], eax
    mov BYTE PTR [esi + 84], 0
    ret
Bad:
    mov edx, OFFSET invalidMsg
    call WriteString
    call Crlf
    jmp AskAgain
ReadGPA ENDP

ReadMarks PROC
AskAgain:
    mov edx, OFFSET marksMsg
    call WriteString
    call ReadInt
    jo Bad                     ; not a number
    cmp eax, 0
    jl Bad
    cmp eax, 100
    jg Bad
    mov [edi + 32], eax
    call AssignGrade
    ret
Bad:
    mov edx, OFFSET invalidMsg
    call WriteString
    call Crlf
    jmp AskAgain
ReadMarks ENDP


; ---------- UPDATE STUDENT ----------
UpdateStudent PROC
    mov edx, OFFSET idMsg
    call WriteString
    call ReadInt
    call FindStudent
    cmp eax, 0
    je NoStudent
    call ShowStudent

UpdateLoop:
    mov edx, OFFSET updateMenu
    call WriteString
    call ReadInt
    cmp eax, 0
    je Done
    cmp eax, 1
    je NewName
    cmp eax, 2
    je NewSemester
    cmp eax, 3
    je NewEmail
    cmp eax, 4
    je NewGPA
    cmp eax, 5
    je NewMarks
    jmp UpdateLoop

NewName:
    call ReadName
    jmp Updated
NewSemester:
    call ReadSemester
    jmp Updated
NewEmail:
    call ReadEmail
    jmp Updated
NewGPA:
    call ReadGPA
    jmp Updated
NewMarks:
    mov ecx, [esi + 88]
    cmp ecx, 0
    je NoCourses
    lea ebx, [esi + 92]
    mov eax, 1
ListCourse:
    call WriteDec
    mov edx, OFFSET dotMsg
    call WriteString
    mov edx, ebx
    call WriteString
    call Crlf
    add ebx, COURSE_SIZE
    inc eax
    dec ecx
    jnz ListCourse

    mov edx, OFFSET pickMsg
    call WriteString
    call ReadInt
    cmp eax, 1
    jl BadPick
    cmp eax, [esi + 88]
    jg BadPick
    dec eax
    imul eax, COURSE_SIZE
    lea edi, [esi + eax + 92]
    call ReadMarks
Updated:
    mov edx, OFFSET updatedMsg
    jmp Show
BadPick:
    mov edx, OFFSET invalidMsg
    jmp Show
NoCourses:
    mov edx, OFFSET noCourseMsg
Show:
    call WriteString
    call Crlf
    jmp UpdateLoop

NoStudent:
    mov edx, OFFSET notFoundMsg
    call WriteString
    call Crlf
Done:
    ret
UpdateStudent ENDP


; ---------- DELETE STUDENT ----------
DeleteStudent PROC
    mov edx, OFFSET idMsg
    call WriteString
    call ReadInt
    call FindStudent
    cmp eax, 0
    je NoStudent
    call ShowStudent

    mov ebx, OFFSET delTitle
    mov edx, OFFSET delAsk
    call MsgBoxAsk
    cmp eax, IDYES
    jne Cancelled

    ; Shift all later records down by one
    mov edi, esi
    mov ecx, studentCount
    imul ecx, RECORD_SIZE
    add ecx, OFFSET students   ; ECX = end of used data
    add esi, RECORD_SIZE
    sub ecx, esi               ; ECX = bytes to move
    cld
    rep movsb
    dec studentCount
    mov edx, OFFSET deletedMsg
    jmp Show
Cancelled:
    mov edx, OFFSET cancelMsg
    jmp Show
NoStudent:
    mov edx, OFFSET notFoundMsg
Show:
    call WriteString
    call Crlf
    ret
DeleteStudent ENDP


; ---------- SHOW ONE RECORD ----------
; ESI = record address
ShowStudent PROC
    push ecx
    push ebx

    mov edx, OFFSET idLabel
    call WriteString
    mov eax, [esi]
    call WriteDec
    call Crlf

    mov edx, OFFSET nameLabel
    call WriteString
    lea edx, [esi + 4]
    call WriteString
    call Crlf

    mov edx, OFFSET semesterLabel
    call WriteString
    mov eax, [esi + 36]
    call WriteDec
    call Crlf

    mov edx, OFFSET emailLabel
    call WriteString
    lea edx, [esi + 40]
    call WriteString
    call Crlf

    mov edx, OFFSET gpaLabel
    call WriteString
    lea edx, [esi + 80]
    call WriteString
    call Crlf

    mov ecx, [esi + 88]
    lea ebx, [esi + 92]
    cmp ecx, 0
    je ShownAll
ShowNext:
    mov edx, OFFSET courseLabel
    call WriteString
    mov edx, ebx
    call WriteString
    call Crlf
    mov edx, OFFSET marksLabel
    call WriteString
    mov eax, [ebx + 32]
    call WriteDec
    call Crlf
    mov edx, OFFSET gradeLabel
    call WriteString
    lea edx, [ebx + 36]
    call WriteString
    call Crlf
    add ebx, COURSE_SIZE
    dec ecx
    jnz ShowNext
ShownAll:
    call Crlf
    pop ebx
    pop ecx
    ret
ShowStudent ENDP


; ---------- VIEW ALL ----------
ViewStudents PROC
    mov ecx, studentCount
    cmp ecx, 0
    je NoRecords

    mov edx, OFFSET viewMsg
    call WriteString
    call Crlf
    mov esi, OFFSET students

ViewLoop:
    call ShowStudent
    add esi, RECORD_SIZE
    dec ecx
    jnz ViewLoop
    ret

NoRecords:
    mov edx, OFFSET noRecordMsg
    call WriteString
    call Crlf
    ret
ViewStudents ENDP


; ---------- SEARCH BY ID ----------
SearchStudent PROC
    mov edx, OFFSET searchMsg
    call WriteString
    call ReadInt
    call FindStudent
    cmp eax, 0
    je StudentNotFound

    mov edx, OFFSET foundMsg
    call WriteString
    call Crlf
    call ShowStudent
    ret

StudentNotFound:
    mov edx, OFFSET notFoundMsg
    call WriteString
    call Crlf
    ret
SearchStudent ENDP


; ---------- BUBBLE SORT BY ID ----------
SortStudents PROC
    cmp studentCount, 2
    jb SortFinished

    mov ecx, studentCount
    dec ecx                    ; number of passes

OuterLoop:
    push ecx                   ; ECX = comparisons this pass
    mov esi, OFFSET students

InnerLoop:
    mov eax, [esi]
    cmp eax, [esi + RECORD_SIZE]
    jbe NoSwap

    push ecx
    push esi
    mov ecx, RECORD_SIZE / 4   ; 83 DWORDs per record
SwapLoop:
    mov eax, [esi]
    xchg eax, [esi + RECORD_SIZE]
    mov [esi], eax
    add esi, 4
    loop SwapLoop
    pop esi
    pop ecx

NoSwap:
    add esi, RECORD_SIZE
    loop InnerLoop

    pop ecx
    loop OuterLoop

SortFinished:
    ret
SortStudents ENDP


; ---------- SAVE STUDENTS ----------
SaveRecords PROC
    mov eax, studentCount
    imul eax, RECORD_SIZE
    mov edx, OFFSET fileName
    mov esi, OFFSET students
    call SaveFile
    cmp eax, 1
    jne SaveFailed
    mov edx, OFFSET saveMsg
    jmp ShowSave
SaveFailed:
    mov edx, OFFSET saveErrorMsg
ShowSave:
    call WriteString
    call Crlf
    ret
SaveRecords ENDP


; ---------- LOAD STUDENTS ----------
LoadRecords PROC
    mov edx, OFFSET fileName
    mov edi, OFFSET students
    mov ecx, MAX_STUDENTS * RECORD_SIZE
    call LoadFile
    xor edx, edx
    mov ebx, RECORD_SIZE
    div ebx
    cmp edx, 0
    jne Damaged
    mov studentCount, eax
    ret
Damaged:
    call DataError
    ret
LoadRecords ENDP


; ---------- BINARY FILE HELPERS ----------
; EDX = file name, ESI = data, EAX = byte count
; Returns EAX = 1 success, 0 failure
SaveFile PROC
    mov byteTotal, eax
    call CreateOutputFile
    cmp eax, INVALID_HANDLE_VALUE
    je WriteFailed
    mov fileHandle, eax
    mov edx, esi
    mov ecx, byteTotal
    call WriteToFile
    mov bytesRead, eax         ; bytes actually written
    mov eax, fileHandle
    call CloseFile
    mov eax, bytesRead
    cmp eax, byteTotal
    jne WriteFailed
    mov eax, 1
    ret
WriteFailed:
    mov eax, 0
    ret
SaveFile ENDP

; EDX = file name, EDI = buffer, ECX = buffer size
; Returns EAX = bytes read (0 if no file yet)
LoadFile PROC
    mov byteTotal, ecx
    call OpenInputFile
    cmp eax, INVALID_HANDLE_VALUE
    je NoFile
    mov fileHandle, eax
    mov edx, edi
    mov ecx, byteTotal
    call ReadFromFile
    jc ReadFailed
    mov bytesRead, eax
    mov eax, fileHandle
    call CloseFile
    mov eax, bytesRead
    ret
NoFile:
    mov eax, 0
    ret
ReadFailed:
    call DataError
    ret
LoadFile ENDP

; Stop before a bad file gets overwritten
DataError PROC
    mov edx, OFFSET loadErrorMsg
    call WriteString
    call Crlf
    exit
DataError ENDP

END main