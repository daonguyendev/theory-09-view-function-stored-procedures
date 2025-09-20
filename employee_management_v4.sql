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



