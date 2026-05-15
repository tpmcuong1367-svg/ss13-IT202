create database products_management;
use products_management;

create table products(
        pro_id char(5) primary key,
    pro_name varchar(100) not null,
    pro_price decimal(10, 2) not null,
    pro_stock int default 0
);

create table orders(
        or_id int primary key auto_increment,
    or_quantity int,
    or_date datetime default current_timestamp,
    pro_id char(5),
    foreign key (pro_id) references products(pro_id)
);

create table history_logs(
       logs_id INT PRIMARY KEY AUTO_INCREMENT,
       event_logs VARCHAR(255) NOT NULL,
       descriptions TEXT,
       date_logs DATETIME DEFAULT CURRENT_TIMESTAMP
);
insert into products
values('p001', 'Ao so mi', 10000, 5),
('p002', 'Ao thun', 17000, 7),
('p003', 'Ao khoac', 15000, 10),
('p004', 'Quan tay', 30000, 8),
('p005', 'Quan short', 20000, 12);

-- Tạo trigger để xử lý các vấn đề sau
-- Vấn đề 1: Trước khi thêm sản phẩm, hãy chuyển đổi tên sản phẩm thành chữ hoa. 

DELIMITER //
     CREATE TRIGGER trigger_before_insert_products
	 BEFORE INSERT ON products
	 FOR EACH ROW 
         BEGIN
            -- logic xử lý chuyển đổi tên thành in hoa
            -- NEW là giá trị mới sau khi thao tác.
            -- Lưu ý: nếu như không dùng các thao tấc như UPDATE, DELETE.
            -- Mà muốn truy cập vào tên cột thì phải dùng từ khóa NEW hoặc OLD.
            SET NEW.pro_name = UPPER(NEW.pro_name);
         END //
DELIMITER ;

INSERT INTO products
VALUES('p006',' Ao ba lo', 20000, 17);

INSERT INTO products
VALUES('p007',' Ao ONG LOE', 16000, 3);

-- Vấn đề 2: Trước khi tạo đơn hàng, phải kiểm tra số lượng tồn kho có đủ hay không. 
DELIMITER //
     CREATE TRIGGER trigger_before_insert_orders
	 BEFORE INSERT ON orders
	 FOR EACH ROW 
         BEGIN
            -- Bước 1: Tạo biến stock để lấy số lượng tồn kho từ bảng products.
            DECLARE stock_temp INT DEFAULT 0;
            SET stock_temp = (SELECT pro_stock FROM products WHERE pro_id =NEW.pro_id);
            -- Bước 2: Dùng IF ELSE để kiểm tra nếu như sai thì văng ra lỗi.
            IF stock_temp < NEW.or_quantity
               THEN SIGNAL SQLSTATE '45000'
                  SET MESSAGE_TEXT = 'Số lượng trong kho không đủ';
            END IF;      
         END //
DELIMITER ;

INSERT INTO orders
VALUES(null, 2, default, 'p007');

-- Yêu cầu 3: Sau khi mua hàng thành công hãy trừ đi số lượng tồn kho trong bảng products.
DELIMITER //
     CREATE TRIGGER trigger_after_insert_orders
	 AFTER INSERT ON orders
	 FOR EACH ROW 
         BEGIN
			UPDATE products 
            SET pro_stock = pro_stock - NEW.or_quantity
            WHERE pro_id = NEW.pro_id;
         END //
DELIMITER ;

INSERT INTO orders
VALUES(null, 5, default, 'p003');

-- Yêu cầu 4: Trước khi cập nhập số lượng mua, kiểm tra số lượng cập nhật không được nhỏ hơn số lượng ban đầu.
DELIMITER //
     CREATE TRIGGER trigger_before_update_orders
	 BEFORE UPDATE ON orders
	 FOR EACH ROW 
         BEGIN
              IF NEW.or_quantity < OLD.or_quantity THEN
              SIGNAL SQLSTATE '45000'
              SET MESSAGE_TEXT = 'Số lượng cập nhật không được nhỏ hơn số lượng ban đầu';
    END IF;  
         END //
DELIMITER ;

INSERT INTO orders
VALUES(null, 5, default, 'p006');

INSERT INTO orders
VALUES(null, 7, default, 'p001');

-- Yêu cầu 5: Sau khi thực hiện thao tác xóa, lưu lại lịch sử xóa đó vào bảng
-- history_logs để quản lý có thể biết xóa đơn hàng gì.
DELIMITER //
     CREATE TRIGGER trigger_after_delete_orders
	 AFTER DELETE ON orders
	 FOR EACH ROW 
         BEGIN
		   INSERT INTO history_logs 
           VALUES(null, 'DELETE', CONCAT('Mã đơn hàng xóa: ', OLD.or_id, ' MÃ sản phẩm xóa: ', OLD.pro_id), default);
         END //
DELIMITER ;

DELETE FROM orders
WHERE or_id = 2;

-- Yêu cầu 6; Sau khi xóa đơn hàng, cập nhật lại số lượng sản phẩm còn lại trong kho.
DELIMITER //
     CREATE TRIGGER trigger_after_delete_orders_2
	 AFTER DELETE ON orders
	 FOR EACH ROW 
         BEGIN
	          UPDATE products 
              SET pro_stock = pro_stock + OLD.or_quantity
			  WHERE pro_id = OLD.pro_id;
         END //
DELIMITER ;
-- Yêu cầu 7: Trước khi cập nhật số lượng mua, phải kiểm tra số lượng tồn kho.
DELIMITER //
CREATE TRIGGER trigger_before_update_orders_check_stock
BEFORE UPDATE ON orders
FOR EACH ROW 
BEGIN
    DECLARE stock_current INT;
    DECLARE diff INT;
    SET stock_current = (SELECT pro_stock FROM products WHERE pro_id = NEW.pro_id);
    SET diff = NEW.or_quantity - OLD.or_quantity;
    IF diff > stock_current THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Số lượng hàng trong kho không đủ để cập nhật đơn hàng';
    END IF;
END //
DELIMITER ;