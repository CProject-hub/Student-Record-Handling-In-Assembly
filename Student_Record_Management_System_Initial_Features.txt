STUDENT RECORD MANAGEMENT SYSTEM Initial Program – Feature and Scope
Description Platform: 32-bit MASM Assembly with Irvine32

1.  PROGRAM OVERVIEW 
   This is an initial, menu-driven Student Record
    Management System. It is designed to manage a small collection of
    student records using MASM assembly language and the Irvine32
    library.

2.  LOGIN SYSTEM

-   The program has only one predefined administrator account.
-   Username: admin
-   Password: 1234
-   The program accepts only these credentials.
-   It does not allow the creation of additional usernames or passwords.
-   It does not store or manage multiple administrator accounts.
-   If the entered username or password is incorrect, the program
    closes.

3.  STUDENT RECORD CAPACITY

-   The program can store a maximum of 20 student records at a time.
-   If all 20 spaces are occupied, the program displays a message that
    storage is full.
-   Each student record contains:
    -   Student ID
    -   Student name
    -   Student marks
-   The student name is stored in a fixed-size field of 32 bytes.
-   Student ID and marks are stored as 32-bit numeric values.

4.  AVAILABLE FEATURES

A. Add Student - Allows the administrator to enter a student’s ID, name
and marks. - Stores the new record in the program’s student-record
array. - Displays a success message after adding a record. - Does not
allow more than 20 records.

B. View All Students - Displays all student records currently loaded in
the program. - Shows each student’s ID, name and marks. - Displays a
message if there are no student records.

C. Search Student - Allows the administrator to search for a student
using the student’s ID. - Displays the student’s details if a matching
ID is found. - Displays a message if no matching student is found.

D. Sort Students by ID - Sorts the student records in ascending order of
student ID. - Uses the Bubble Sort method. - The complete student
records are swapped so that each student’s name and marks remain
associated with the correct ID.

E. Save Records - Saves the current student records to a file named
students.dat. - The records are saved in binary format. - The save
option can be selected from the main menu. - The program also attempts
to save records automatically when the administrator selects Exit.

F. Load Previously Saved Records - When the program starts after a
successful login, it attempts to load records from students.dat. - If
the file exists, the program reads the saved records into memory. - If
the file does not exist, the program starts with an empty student list.

5.  MAIN MENU The program provides these options:

6.  Add Student

7.  View All Students

8.  Search Student

9.  Sort Students by ID

10. Save Records

11. Exit

12. CURRENT LIMITATIONS

-   Only one administrator account is supported.
-   The administrator username and password are fixed in the source
    code.
-   The program cannot register new administrator accounts or store
    multiple credentials.
-   The maximum student-record capacity is 20.
-   The program does not currently provide options to update or delete
    student records.
-   It does not check for duplicate student IDs.
-   It does not validate marks or other numeric input ranges.
-   Student records are stored in a fixed-size binary format.
-   File handling uses the Irvine32 library procedures; it does not
    directly implement Win32 API file operations.
-   This is an initial educational implementation and is not intended
    for real-world secure record management.

7.  SUMMARY The initial program provides a basic administrator login,
    student record entry, record display, ID-based searching, sorting by
    student ID, and file saving/loading. Its current limits are one
    predefined administrator account and a maximum capacity of 20
    student records. Additional features are not included in this
    initial version.
