# Academic Credentials Registry Smart Contract

A decentralized smart contract platform for educational institutions to issue, manage, and verify academic credentials on the blockchain. This system provides tamper-proof recording of educational achievements while maintaining institutional control and student privacy.

## Overview

The Academic Credentials Registry enables educational institutions to create a permanent, verifiable record of student achievements on the blockchain. The platform supports institutional accreditation, course management, student enrollment tracking, and certificate issuance with built-in verification mechanisms.

## Core Features

### Institution Management
- Registration of educational institutions with unique identifiers
- Accreditation approval system with tier-based quality levels (1-5)
- Quick lookup for accredited institution status
- Administrative oversight by system administrator

### Course Catalog
- Creation and management of academic courses
- Course metadata including title, description, duration, and credit hours
- Instructor assignment and transfer capabilities
- Course accreditation approval process
- Duration constraints: 1-52 weeks
- Credit hours range: 1-10 credits

### Student Enrollment
- Enrollment tracking for students in courses
- Completion status monitoring
- Grade recording (0-100 scale)
- Enrollment timestamp tracking
- Prevention of duplicate enrollments

### Certificate Issuance
- Blockchain-based certificate generation
- SHA256 verification hash for authenticity
- Certificate validity period of approximately 10 years (520 weeks)
- Revocation capabilities for fraud prevention
- Immutable credential records

## Technical Specifications

### Validation Constraints

**Course Duration**
- Minimum: 1 week
- Maximum: 52 weeks (1 year)

**Credit Hours**
- Minimum: 1 credit
- Maximum: 10 credits

**Grade Scale**
- Minimum: 0
- Maximum: 100

**String Lengths**
- Names: Maximum 256 characters
- Descriptions: Maximum 512 characters

**Certificate Validity**
- Duration: 520 weeks (approximately 10 years)

**Hash Requirements**
- Type: SHA256
- Length: 32 bytes

### Error Codes

**Authorization Errors**
- ERR-UNAUTHORIZED-ACCESS (101): Caller lacks required permissions
- ERR-INSUFFICIENT-PERMISSIONS (115): Insufficient permissions for operation

**Entity Lookup Errors**
- ERR-INSTITUTION-NOT-FOUND (102): Referenced institution does not exist
- ERR-COURSE-NOT-FOUND (103): Referenced course does not exist
- ERR-CERTIFICATE-NOT-FOUND (107): Referenced certificate does not exist
- ERR-STUDENT-NOT-ENROLLED (109): Student not enrolled in specified course

**Duplicate Prevention Errors**
- ERR-COURSE-ALREADY-EXISTS (104): Course already exists
- ERR-CERTIFICATE-ALREADY-EXISTS (108): Certificate already exists

**Validation Errors**
- ERR-INVALID-DURATION (105): Course duration outside valid range
- ERR-INVALID-CREDITS (106): Credit hours outside valid range
- ERR-INVALID-GRADE (111): Grade outside valid range
- ERR-INVALID-INPUT-LENGTH (113): Input exceeds maximum length
- ERR-INVALID-PRINCIPAL (116): Invalid wallet address
- ERR-INVALID-ID (117): Invalid identifier (must be greater than zero)
- ERR-INVALID-HASH (118): Invalid hash format or length

**Approval Status Errors**
- ERR-COURSE-NOT-APPROVED (110): Course lacks accreditation
- ERR-INSTITUTION-NOT-APPROVED (112): Institution lacks accreditation
- ERR-CERTIFICATE-EXPIRED (114): Certificate validity period has ended

## Public Functions

### Institution Functions

**register-institution**
```clarity
(register-institution (institution-name (string-ascii 256)) (institution-wallet principal))
```
Registers a new educational institution. Only callable by system administrator.

Returns: Institution ID (uint)

**approve-institution**
```clarity
(approve-institution (institution-id uint) (accreditation-tier uint))
```
Approves institution accreditation with specified tier level (1-5). Only callable by system administrator.

Returns: Boolean success indicator

### Course Functions

**create-course**
```clarity
(create-course 
  (course-title (string-ascii 256))
  (institution-id uint)
  (course-description (string-ascii 512))
  (weeks uint)
  (credit-hours uint)
  (instructor-wallet principal))
```
Creates a new academic course under an accredited institution. Callable by institution wallet or system administrator.

Returns: Course ID (uint)

**approve-course**
```clarity
(approve-course (course-id uint))
```
Approves a course for official accreditation. Callable by system administrator or parent institution.

Returns: Boolean success indicator

**transfer-instructor**
```clarity
(transfer-instructor (course-id uint) (new-instructor principal))
```
Transfers course to a new instructor. Callable by current instructor or institution.

Returns: Boolean success indicator

### Enrollment Functions

**enroll-student**
```clarity
(enroll-student (student-wallet principal) (course-id uint))
```
Enrolls a student in an accredited course. Callable by student, institution, or instructor.

Returns: Boolean success indicator

**complete-course**
```clarity
(complete-course (student-wallet principal) (course-id uint) (final-grade uint))
```
Records student course completion with final grade. Callable by instructor or institution.

Returns: Boolean success indicator

### Certificate Functions

**issue-certificate**
```clarity
(issue-certificate (student-wallet principal) (course-id uint) (hash-data (buff 32)))
```
Issues a blockchain certificate for completed coursework. Callable by institution or instructor.

Returns: Certificate ID (uint)

**revoke-certificate**
```clarity
(revoke-certificate (certificate-id uint))
```
Revokes a previously issued certificate. Callable by system administrator or issuing institution.

Returns: Boolean success indicator

## Read-Only Functions

**verify-certificate**
```clarity
(verify-certificate (certificate-id uint))
```
Verifies certificate authenticity and validity status.

Returns: Certificate details tuple

**get-institution**
```clarity
(get-institution (institution-id uint))
```
Retrieves complete institution record.

Returns: Optional institution data

**get-course**
```clarity
(get-course (course-id uint))
```
Retrieves complete course record.

Returns: Optional course data

**get-enrollment**
```clarity
(get-enrollment (student-wallet principal) (course-id uint))
```
Retrieves student enrollment record.

Returns: Optional enrollment data

**get-certificate**
```clarity
(get-certificate (certificate-id uint))
```
Retrieves complete certificate record.

Returns: Optional certificate data

**is-institution-accredited**
```clarity
(is-institution-accredited (institution-wallet principal))
```
Checks institution accreditation status.

Returns: Boolean accreditation status

**get-institution-count**
```clarity
(get-institution-count)
```
Returns total number of registered institutions.

Returns: Count (uint)

**get-course-count**
```clarity
(get-course-count)
```
Returns total number of created courses.

Returns: Count (uint)

**get-certificate-count**
```clarity
(get-certificate-count)
```
Returns total number of issued certificates.

Returns: Count (uint)

## Usage Workflow

### Basic Setup Flow

1. System administrator registers educational institution using `register-institution`
2. Administrator approves institution with `approve-institution`, assigning accreditation tier
3. Institution creates courses using `create-course`
4. Administrator or institution approves courses with `approve-course`

### Student Certification Flow

1. Student, instructor, or institution enrolls student using `enroll-student`
2. Student completes coursework
3. Instructor or institution records completion with `complete-course`, including final grade
4. Institution or instructor issues certificate using `issue-certificate` with verification hash
5. Anyone can verify certificate authenticity using `verify-certificate`

### Administrative Actions

- Transfer course instructors using `transfer-instructor`
- Revoke fraudulent or erroneous certificates using `revoke-certificate`
- Query system statistics using count functions

## Security Considerations

- Only system administrator can register and approve institutions
- Only accredited institutions can create courses
- Only enrolled students can receive certificates
- Certificates include cryptographic hashes for verification
- Certificate revocation capability prevents fraud
- Principal validation prevents burn address usage
- Duplicate prevention protects data integrity

## Data Structures

### Institution Registry
Stores institution name, wallet address, accreditation status, tier level, and registration timestamp.

### Course Catalog
Contains course title, institution reference, description, duration, credits, accreditation status, creation timestamp, and instructor.

### Enrollment Records
Tracks enrollment timestamp, completion status, grade, and completion timestamp.

### Certificate Registry
Records recipient, course reference, institution reference, issuance timestamp, expiration timestamp, grade, verification hash, and validity status.