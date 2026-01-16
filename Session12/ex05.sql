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

DELIMITER $$
CREATE PROCEDURE IncreaseSalary(IN p_emp_id INT,IN p_new_salary DECIMAL(10,2),IN p_reason TEXT)
BEGIN 
	DECLARE v_old_salary DECIMAL(10,2);
    DECLARE v_count INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN 
		ROLLBACK;
	END;
    
	START TRANSACTION;
    
    SELECT COUNT(*) INTO v_count
    FROM employees
    WHERE employee_id = p_emp_id;
    
    IF v_count = 0 THEN
		ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhân viên không tồn tại';
	ELSE
		SELECT base_salary INTO v_old_salary
        FROM salaries
        WHERE employee_id = p_emp_id;
        
        UPDATE employees 
        SET base_salary = p_new_salary
        WHERE employee_id = p_emp_id;
        
        INSERT INTO salary_history(employee_id,old_salary,new_salary,change_date,reason)
		VALUES (p_emp_id,v_old_salary,p_new_salary,NOW(),p_reason);
        
        COMMIT;
	END IF;
END $$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE DeleteEmployee(IN emp_id INT)
BEGIN 
    DECLARE v_count INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION 
    BEGIN 
		ROLLBACK;
	END;
    
	START TRANSACTION;
    
    SELECT COUNT(*) INTO v_count
    FROM employees
    WHERE employee_id = p_emp_id;
    
    IF v_count = 0 THEN
		ROLLBACK;
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Nhân viên không tồn tại';
	ELSE
		DELETE FROM employees WHERE employee_id = p_emp_id;
        DELETE FROM salaries WHERE employee_id = p_emp_id;
        COMMIT;
	END IF;
END $$
DELIMITER ;