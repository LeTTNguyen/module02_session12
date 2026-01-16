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

DELIMITER $$
CREATE PROCEDURE sp_create_order(IN p_customer_id INT,IN p_product_id INT,
IN p_quantity INT, IN p_price DECIMAL(10,2))
BEGIN 
	DECLARE current_quantity INT;
    DECLARE new_order_id INT;
    SELECT stock_quantity INTO current_quantity
    FROM inventory
    WHERE product_id = NEW.p_product_id
    FOR UPDATE;
	START TRANSACTION;
    IF current_quantity < p_quantity THEN 
		ROLLBACK;
        SELECT 'Không đủ số lượng tồn kho' AS message;
	ELSE
		INSERT INTO orders(customer_id)
        VALUES (p_customer_id);
        
        SELECT order_id INTO new_order_id
        FROM orders
        WHERE customer_id = p_customer_id
        FOR UPDATE;
        
        INSERT INTO order_items(order_id,product_id,quantity,price)
        VALUES (new_order_id,p_product_id,p_quantity,p_price);
        
        UPDATE inventory
		SET stock_quantity = stock_quantity - p_quantity
		WHERE product_id = product_id;
        
        COMMIT;
	END IF;
END $$
DELIMITER ;

DROP PROCEDURE sp_create_order;

DELIMITER $$
CREATE PROCEDURE sp_cancel_order(IN p_order_id INT)
BEGIN 
	DECLARE v_status ENUM('Pending', 'Completed', 'Cancelled');
    DECLARE v_quantity INT;
    DECLARE v_product_id INT;
    START TRANSACTION;
    
    SELECT status INTO v_status
    FROM orders
    WHERE order_id = p_order_id
    FOR UPDATE;
    
    SELECT quantity, product_id INTO v_quantity,v_product_id
    FROM order_items
    WHERE order_id = p_order_id
    FOR UPDATE;
    
    IF v_status <> 'Pending' THEN
		ROLLBACK;
        SELECT 'Không phải Pending' AS message;
	ELSE
		UPDATE inventory
		SET stock_quantity = stock_quantity + v_quantity
		WHERE product_id = v_product_id;
        
        UPDATE orders 
        SET status = 'Cancelled'
        WHERE order_id = p_order_id;
        
        COMMIT;
	END IF;
END $$
DELIMITER ;

DROP PROCEDURE sp_cancel_order;