CREATE DATABASE ecommerce;
USE ecommerce;
-- 1. Bảng customers (Khách hàng)
CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    phone VARCHAR(20),
    address TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Bảng orders (Đơn hàng)
CREATE TABLE orders (
    order_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    order_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    total_amount DECIMAL(10,2) DEFAULT 0,
    status ENUM('Pending', 'Completed', 'Cancelled') DEFAULT 'Pending',
    FOREIGN KEY (customer_id) REFERENCES customers(customer_id) ON DELETE CASCADE
);

-- 3. Bảng products (Sản phẩm)
CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(255) NOT NULL,
    price DECIMAL(10,2) NOT NULL,
    description TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 4. Bảng order_items (Chi tiết đơn hàng)
CREATE TABLE order_items (
    order_item_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL CHECK (quantity > 0),
    price DECIMAL(10,2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(product_id)
);

-- 5. Bảng inventory (Kho hàng)
CREATE TABLE inventory (
    product_id INT PRIMARY KEY,
    stock_quantity INT NOT NULL CHECK (stock_quantity >= 0),
    last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    FOREIGN KEY (product_id) REFERENCES products(product_id) ON DELETE CASCADE
);

-- 6. Bảng payments (Thanh toán)
CREATE TABLE payments (
    payment_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    payment_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    payment_method ENUM('Credit Card', 'PayPal', 'Bank Transfer', 'Cash') NOT NULL,
    status ENUM('Pending', 'Completed', 'Failed') DEFAULT 'Pending',
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
);

CREATE TABLE order_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT,
    order_id INT NOT NULL,
    old_status ENUM('Pending', 'Completed', 'Cancelled'),
    new_status ENUM('Pending', 'Completed', 'Cancelled'),
    log_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (order_id) REFERENCES orders(order_id) ON DELETE CASCADE
);

DELIMITER $$
CREATE TRIGGER before_insert_check_payment
BEFORE INSERT ON payments
FOR EACH ROW
BEGIN 
	DECLARE order_total DECIMAL(10,2);
    
    SELECT total_amount INTO order_total
    FROM orders
    WHERE order_id = NEW.order_id;
    
    IF order_total IS NULL THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Đơn hàng không tồn tại';
	END IF;
    
    IF order_total <> NEW.amount THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Số tiền thanh toán không khớp với tổng tiền đơn hàng';
	END IF;
END $$
DELIMITER ;


DELIMITER $$
CREATE TRIGGER after_update_order_status
AFTER UPDATE  ON orders
FOR EACH ROW
BEGIN 
	IF NEW.status <> OLD.status THEN
		INSERT INTO order_logs(order_id,old_status,new_status,log_date)
        VALUES (OLD.order_id, OLD.status, NEW.status,NOW());
	END IF;
END $$
DELIMITER ;

DELIMITER $$
CREATE PROCEDURE  sp_update_order_status_with_payment(IN p_order_id INT,
IN p_new_status ENUM('Pending', 'Completed', 'Cancelled'),
IN  p_payment_amount DECIMAL(10,2),IN p_payment_method ENUM('Credit Card', 'PayPal', 'Bank Transfer', 'Cash') )
BEGIN 
	DECLARE v_status ENUM('Pending', 'Completed', 'Cancelled');
	DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Đã xảy ra lỗi hệ thống!' AS message;
    END;
    
	START TRANSACTION;
    
    SELECT status INTO v_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;
    
    IF v_status <> p_new_status THEN 
		ROLLBACK;
        SELECT 'Trạng thái đơn hàng không thay đổi' AS message;
    END IF;
    
    IF p_new_status = 'Completed' THEN 
		INSERT INTO payments(order_id,payment_date,amount,payment_method,status)
        VALUES (p_order_id,NOW(),p_payment_amount,p_payment_method,p_new_status);
    END IF;
    
    UPDATE status 
    SET status = p_new_status
    WHERE order_id = p_order_id;
    
    COMMIT;
END $$
DELIMITER ;


