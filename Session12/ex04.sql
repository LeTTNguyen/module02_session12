CREATE DATABASE employee_management;
USE employee_management;
-- 1. Bảng departments (Phòng ban)
CREATE TABLE departments (
    department_id INT PRIMARY KEY AUTO_INCREMENT,
    department_name VARCHAR(255) NOT NULL
);

-- 2. Bảng employees (Nhân viên)
CREATE TABLE employees (
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    hire_date DATE NOT NULL,
    department_id INT NOT NULL,
    FOREIGN KEY (department_id) REFERENCES departments(department_id) ON DELETE CASCADE
);

-- 3. Bảng attendance (Chấm công)
CREATE TABLE attendance (
    attendance_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id INT NOT NULL,
    check_in_time DATETIME NOT NULL,
    check_out_time DATETIME,
    total_hours DECIMAL(5,2),
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);

-- 4. Bảng salaries (Bảng lương)
CREATE TABLE salaries (
    employee_id INT PRIMARY KEY,
    base_salary DECIMAL(10,2) NOT NULL,
    bonus DECIMAL(10,2) DEFAULT 0,
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);

-- 5. Bảng salary_history (Lịch sử lương)
CREATE TABLE salary_history (
    history_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_id INT NOT NULL,
    old_salary DECIMAL(10,2),
    new_salary DECIMAL(10,2),
    change_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    reason TEXT,
    FOREIGN KEY (employee_id) REFERENCES employees(employee_id) ON DELETE CASCADE
);

--    Tạo Trigger kiểm tra địa chỉ email của nhân viên mới. 
-- Nếu email không có đuôi @company.com, Trigger sẽ tự động thêm đuôi này vào.
DELIMITER $$
CREATE TRIGGER before_employees_insert_email
BEFORE INSERT ON employees
FOR EACH ROW
BEGIN 
	IF NEW.email NOT LIKE '%@%' THEN
		SET NEW.email = CONCAT(NEW.email, '@company.com');
	END IF;
END $$
DELIMITER ;

--     Tạo Trigger tự động tạo bản ghi lương cơ bản trong bảng salaries sau khi
-- một nhân viên mới được thêm vào. Mức lương mặc định là 10,000.00 và không có thưởng.
DELIMITER $$
CREATE TRIGGER after_insert_salaries_base_salary
AFTER INSERT ON salaries
FOR EACH ROW
BEGIN 
	UPDATE salaries
    SET base_salary = 10000.00 
    WHERE employee_id = NEW.employee_id;
END $$
DELIMITER ;

--     Tạo Trigger tự động tính toán tổng số giờ làm (total_hours) dựa trên
-- thời gian check-in và check-out khi cột check_out_time được cập nhật.

DELIMITER $$
CREATE TRIGGER before_update_total_hours 
BEFORE UPDATE ON attendance
FOR EACH ROW
BEGIN 
	IF NEW.check_out_time THEN 
		IF NEW.check_out_time <= NEW.check_in_time THEN 
			SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Thời gian check out phải lớn hơn check in';
		END IF;
        SET NEW.total_hours = TIMESTAMPDIFF(MINUTE,NEW.check_in_time,NEW.check_out_time)/60;
    END IF;
END $$
DELIMITER ;



