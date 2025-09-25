create database employee_management_v4 
collate Latin1_General_100_CI_AS_SC_UTF8;

use employee_management_v4;

-- use master;
-- drop database employee_management_v3;

create table departments (
	id	int not null primary key identity(1,1),
	name nvarchar(45) not null
);

insert into departments(name) values
('HR'), ('Marketing'), ('Sales'), ('IT');

create table employees (
	id int not null primary key identity(1,1),
	full_name nvarchar(100) not null,
	birth_date date not null,
	salary decimal(12, 2),
	department_id int not null,
	foreign key (department_id) references departments(id)
);

insert into employees(full_name, birth_date, salary, department_id) values
(N'Nguyễn Văn Tý', '2003-01-01', 15000, 1),
(N'Nguyễn Thị Sửu', '2000-01-01', 18000, 1),
(N'Lê Thị Dần', '1999-01-01', 20000, 2),
(N'Trần Văn Mão', '2007-01-01', 15000, 2),
(N'Lê Thị Thìn', '2007-01-01', 15000, 2),
(N'Trần Văn Tỵ', '2005-01-01', 15000, 3),
(N'Đinh Tiến Ngọ', '2005-01-01', 15000, 3),
(N'Lê Thị Mùi', '2007-01-01', 15000, 3),
(N'Trần Văn Thân', '2005-01-01', 15000, 3),
(N'Đinh Tiến Dậu', '2005-01-01', 15000, 3),
(N'Trần Văn Tuất', '2005-01-01', 15000, 3),
(N'Đinh Tiến Hợi', '2005-01-01', 15000, 4)
;

select * from departments;
select * from employees;
select count(id) from employees;

-- 1. View:
create view vw_employee_department as
select e.id, e.full_name, e.salary, d.name 
from employees e
join departments d on e.department_id = d.id;

-- Use case: thay vì cho phòng kế toán truy vấn 
-- trực tiếp nhiều bảng phức tạp, 
-- họ chỉ cần truy vấn qua view:
-- => Giúp đơn giản hóa, tăng bảo mật 
-- (ẩn cột nhạy cảm như birth_date).
select * from vw_employee_department;

-- 2. Function:
-- Scalar Function: Trả về một giá trị (ví dụ tính tuổi).
-- Inline Table-Valued Function (Inline TVF): Trả về bảng, định nghĩa bằng 1 câu SELECT.
-- Multi-Statement Table-Valued Function (MSTVF): Trả về bảng, có nhiều câu lệnh xử lý bên trong.

-- Ví dụ: Tính tuổi nhân viên
create function fn_GetAge(@BirthDate date)
returns int
as
begin
    return datediff(year, @BirthDate, getdate())
end

-- Gọi function:
select full_name, dbo.fn_GetAge(birth_date) as age from employees;

-- 3. Stored Procedures
-- Ưu điểm: 
-- Tăng hiệu năng (được biên dịch sẵn),
-- Bảo mật tốt hơn vì có thể phân quyền cho SP 
-- phân quyền trực tiếp cho bảng. 
-- Tái sử dụng tốt, dễ bảo trì

-- Nhược điểm:
-- Khó version control nếu không quản lý chặt
-- Debug phức tạp hơn code app
-- Phụ thuộc mạnh vào SQL Server 
-- (giảm tính linh hoạt khi migrate DB)

-- Ví dụ 1:
CREATE PROCEDURE sp_GetEmployeesByDept
    @DeptID INT
AS
BEGIN
    SELECT e.full_name, e.salary
    FROM employees e
    WHERE e.department_id = @DeptID;
END

EXEC sp_GetEmployeesByDept @DeptID = 1;

-- Ví dụ 2: thêm nhân viên mới, nếu lương < 3000 thì raise warning
CREATE PROCEDURE sp_AddEmployee
    @FullName NVARCHAR(100),
    @BirthDate DATE,
    @Salary DECIMAL(12,2),
    @DeptID INT
AS
BEGIN
    IF @Salary < 3000
    BEGIN
        PRINT 'Warning: Salary is below minimum threshold!';
    END

    INSERT INTO employees(full_name, birth_date, salary, department_id)
    VALUES(@FullName, @BirthDate, @Salary, @DeptID);
END

EXEC sp_AddEmployee 
    @FullName = 'Nguyen Van A',
    @BirthDate = '1995-01-01',
    @Salary = 2500,
    @DeptID = 1;

-- 4. Index
-- 4.1. Clustered Index
-- Định nghĩa: Là index mà dữ liệu trong bảng được sắp xếp vật lý (physical order) theo key của index.
-- => Mỗi bảng chỉ có 1 clustered index (vì dữ liệu chỉ có thể sắp xếp theo 1 cách).
-- Vị trí lưu trữ: Dữ liệu nằm trực tiếp trong leaf node của clustered index.
-- Ví dụ: Khi bạn tạo PRIMARY KEY mà không chỉ định gì thêm, SQL Server mặc định tạo Clustered Index trên cột đó.
-- Ưu điểm:
-- + Truy vấn tìm theo range (BETWEEN, >, <) rất nhanh vì dữ liệu đã được sắp xếp.
-- + Tốt cho cột thường xuyên dùng để ORDER BY hoặc JOIN.
-- Nhược điểm:
-- + Insert/Update có thể chậm nếu giá trị key không tuần tự (dễ gây phân mảnh).
-- + Không thể có 2 clustered index trong 1 bảng.

-- 4.2. Non-clustered Index
-- Định nghĩa: Là index riêng biệt với dữ liệu, chỉ lưu key + pointer trỏ tới dữ liệu gốc (trong clustered index hoặc heap).
-- Một bảng có thể có nhiều non-clustered index.
-- Vị trí lưu trữ: Leaf node chứa key và Row Locator (trỏ tới hàng dữ liệu thật).
-- Ưu điểm:
-- + Tạo được nhiều index theo nhiều tiêu chí tìm kiếm khác nhau
-- + Có thể dùng INCLUDE để tạo index giúp tránh truy xuất dữ liệu gốc
-- Nhược điểm:
-- + Tốn thêm dung lượng lưu trữ.
-- + Khi truy vấn không cover đủ cột -> cần thêm Key Lookup để lấy dữ liệu từ clustered index → có thể tốn chi phí.

-- Tóm gọn:
-- + Clustered Index = chính dữ liệu (sorted).
-- + Non-Clustered Index = bản copy nhẹ (key + pointer), có thể có nhiều cái, để tăng tốc cho nhiều kiểu truy vấn khác nhau.
USE employee_management_v4;
GO

/* 1) Unique index cho phòng ban để ngăn tên trùng lặp */
CREATE UNIQUE NONCLUSTERED INDEX UX_departments_name
ON dbo.departments(name);
GO

/* 2) Covering index cho truy vấn trong sp_GetEmployeesByDept:
      SELECT full_name, salary FROM employees WHERE department_id = @DeptID
   - Key: department_id (điều kiện WHERE)
   - INCLUDE: full_name, salary (các cột cần SELECT)  → tránh Key Lookup
*/
CREATE NONCLUSTERED INDEX IX_employees_dept_cover
ON dbo.employees(department_id)
INCLUDE (full_name, salary);
GO

/* 3) Index hỗ trợ truy vấn theo phòng ban + lọc theo salary (range):
      Ví dụ: nhân viên phòng X lương >= Y
   - Composite key: (department_id, salary DESC)
*/
CREATE NONCLUSTERED INDEX IX_employees_dept_salary
ON dbo.employees(department_id, salary DESC);
GO

/* 4) (Tuỳ chọn) Filtered index nếu có quy ước “lương tối thiểu”
      Ví dụ nhiều truy vấn tìm nhân viên lương >= 15000
*/
CREATE NONCLUSTERED INDEX IX_employees_dept_salary_min15k
ON dbo.employees(department_id)
INCLUDE (full_name, salary)
WHERE salary >= 15000;   -- filtered
GO

/* 5) Demo: Bật thống kê IO/TIME để thấy tác dụng index (chạy trên SSMS)
*/
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- a) Truy vấn đang được proc dùng (đã được cover bởi IX_employees_dept_cover)
SELECT e.full_name, e.salary
FROM dbo.employees AS e
WHERE e.department_id = 1;
GO

-- b) Truy vấn lọc theo salary trong 1 phòng ban (sẽ tận dụng IX_employees_dept_salary hoặc filtered index)
SELECT e.id, e.full_name, e.salary
FROM dbo.employees AS e
WHERE e.department_id = 2 AND e.salary >= 15000
ORDER BY e.salary DESC;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

/* 6) Kiểm tra nhanh các index đã tạo */
SELECT
    t.name  AS table_name,
    i.name  AS index_name,
    i.is_unique,
    i.type_desc,
    i.is_disabled,
    i.filter_definition
FROM sys.indexes i
JOIN sys.tables t ON t.object_id = i.object_id
WHERE t.name IN ('employees','departments')
ORDER BY t.name, i.index_id;
GO

-- Thống kê hiệu suất truy vấn
-- 1. Tạo dữ liệu lớn (200k dòng)
USE employee_management_v4;
GO

-- Kiểm tra số dòng hiện tại
SELECT COUNT(*) AS rowcount_before FROM dbo.employees;

-- Tạo 200k bản ghi synthetic (không đụng dữ liệu gốc)
;WITH N AS (
    SELECT 1 AS n
    UNION ALL SELECT 1
), N2 AS (
    SELECT 1 AS n FROM N a CROSS JOIN N b
), N4 AS (
    SELECT 1 AS n FROM N2 a CROSS JOIN N2 b
), N8 AS (
    SELECT 1 AS n FROM N4 a CROSS JOIN N4 b
), N16 AS (
    SELECT 1 AS n FROM N8 a CROSS JOIN N8 b
), Nums AS (
    SELECT TOP (200000) ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS n
    FROM N16 a CROSS JOIN N8 b
)
INSERT INTO dbo.employees(full_name, birth_date, salary, department_id)
SELECT 
  CONCAT(N'Employee ', n) AS full_name,
  DATEADD(DAY, (n % 5000), '1985-01-01') AS birth_date,
  CAST(10000 + (n % 20000) AS DECIMAL(12,2)) AS salary,
  (n % 4) + 1 AS department_id
FROM Nums
OPTION (MAXRECURSION 0);

SELECT COUNT(*) AS rowcount_after FROM dbo.employees;
GO

-- Cập nhật thống kê để Optimizer có số liệu mới
UPDATE STATISTICS dbo.employees WITH FULLSCAN;
GO

-- 2. Dọn cache (so sánh “cold cache” công bằng – cần quyền sysadmin)
CHECKPOINT;
DBCC DROPCLEANBUFFERS;  -- clear buffer cache (data pages)
DBCC FREEPROCCACHE;     -- clear plan cache
GO

-- 3. Bật đo đạc
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

-- 4. So sánh các truy vấn
-- Case 1: Truy vấn được cover bởi index (nhanh)
-- Dùng index đã khuyến nghị trước đó: 
-- IX_employees_dept_cover (department_id) INCLUDE(full_name, salary)
-- Nếu chưa có thì tạo:
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name='IX_employees_dept_cover')
  CREATE NONCLUSTERED INDEX IX_employees_dept_cover
  ON dbo.employees(department_id)
  INCLUDE(full_name, salary);
GO

-- Query cover đủ cột -> tránh Key Lookup
select * from dbo.employees;

SELECT e.full_name, e.salary
FROM dbo.employees AS e
WHERE e.department_id = 2
OPTION (RECOMPILE);  -- tránh plan cũ & sniffing
GO

-- Case 2: Truy vấn KHÔNG cover (chậm hơn do Key Lookup)
-- Thêm cột ngoài cover để buộc phải Lookup vào clustered index
SELECT e.full_name, e.salary, e.birth_date
FROM dbo.employees AS e
WHERE e.department_id = 2
OPTION (RECOMPILE);
GO

-- 5. Tắt đo đạc khi xong
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO








