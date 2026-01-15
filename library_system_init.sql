-- 创建图书馆系统数据库，指定字符集为utf8mb4（支持中文+特殊符号，避免乱码）
CREATE DATABASE IF NOT EXISTS library_system 
DEFAULT CHARACTER SET utf8mb4 
DEFAULT COLLATE utf8mb4_general_ci;

-- 切换到该数据库（后续所有操作都在这个库下）
USE library_system;

-- 图书分类：小说、科技、历史等
CREATE TABLE IF NOT EXISTS categories (
    category_id INT AUTO_INCREMENT COMMENT '分类ID（主键）',
    name VARCHAR(50) NOT NULL COMMENT '分类名称（如科幻小说）',
    description VARCHAR(200) DEFAULT '' COMMENT '分类描述',
    PRIMARY KEY (category_id),
    UNIQUE KEY uk_category_name (name) -- 分类名称唯一
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='图书分类表';

-- 读者信息：学生/教师/社会人士
CREATE TABLE IF NOT EXISTS readers (
    reader_id INT AUTO_INCREMENT COMMENT '读者ID（主键）',
    name VARCHAR(50) NOT NULL COMMENT '读者姓名',
    phone VARCHAR(20) COMMENT '手机号',
    id_card VARCHAR(20) COMMENT '身份证号',
    gender ENUM('男','女','其他') DEFAULT '男' COMMENT '性别',
    reader_type ENUM('学生','教师','社会人士') NOT NULL COMMENT '读者类型',
    card_number VARCHAR(20) NOT NULL COMMENT '读者卡号',
    card_status ENUM('正常','挂失','冻结') DEFAULT '正常' COMMENT '卡号状态',
    max_borrow_count INT NOT NULL DEFAULT 5 COMMENT '最大借阅数量（学生5本，教师10本）',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (reader_id),
    UNIQUE KEY uk_reader_card (card_number), -- 卡号唯一
    UNIQUE KEY uk_reader_phone (phone),      -- 手机号唯一
    UNIQUE KEY uk_reader_idcard (id_card)    -- 身份证号唯一
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='读者信息表';

-- 图书信息：关联分类表（修正status枚举值，新增'借出'）
CREATE TABLE IF NOT EXISTS books (
    book_id INT AUTO_INCREMENT COMMENT '图书ID（主键）',
    isbn VARCHAR(20) NOT NULL COMMENT 'ISBN编号',
    title VARCHAR(100) NOT NULL COMMENT '图书名称',
    author VARCHAR(50) NOT NULL COMMENT '作者',
    publisher VARCHAR(50) DEFAULT '' COMMENT '出版社',
    publish_date DATE COMMENT '出版日期',
    category_id INT COMMENT '分类ID（关联分类表）',
    location VARCHAR(50) DEFAULT '' COMMENT '馆藏位置（如A区1架）',
    total_copies INT NOT NULL DEFAULT 1 COMMENT '总库存',
    available_copies INT NOT NULL DEFAULT 1 COMMENT '可用库存（可借阅）',
    -- 关键修正：新增'借出'枚举值，匹配插入数据的需求
    status ENUM('在馆','下架','丢失','借出') DEFAULT '在馆' COMMENT '图书状态',
    PRIMARY KEY (book_id),
    UNIQUE KEY uk_book_isbn (isbn), -- ISBN唯一
    -- 外键关联分类表：删除分类时，先删除该分类下的图书
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='图书信息表';

-- 图书馆工作人员：含普通馆员/管理员（用role区分）
CREATE TABLE IF NOT EXISTS staff (
    staff_id INT AUTO_INCREMENT COMMENT '工作人员ID（主键）',
    username VARCHAR(50) NOT NULL COMMENT '登录账号',
    password VARCHAR(50) NOT NULL DEFAULT '123456' COMMENT '登录密码（作业阶段明文，实际可加密）',
    name VARCHAR(50) NOT NULL COMMENT '姓名',
    gender ENUM('男','女','其他') DEFAULT '男' COMMENT '性别',
    phone VARCHAR(20) COMMENT '手机号',
    role ENUM('普通馆员','管理员') DEFAULT '普通馆员' COMMENT '角色',
    status ENUM('在职','离职') DEFAULT '在职' COMMENT '状态',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    PRIMARY KEY (staff_id),
    UNIQUE KEY uk_staff_username (username) -- 账号唯一
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='工作人员表';

-- 借阅记录：关联读者/图书表
CREATE TABLE IF NOT EXISTS borrow_records (
    record_id INT AUTO_INCREMENT COMMENT '借阅记录ID（主键）',
    reader_id INT NOT NULL COMMENT '读者ID（关联读者表）',
    book_id INT NOT NULL COMMENT '图书ID（关联图书表）',
    borrow_date DATETIME DEFAULT CURRENT_TIMESTAMP COMMENT '借阅日期',
    due_date DATETIME NOT NULL COMMENT '应还日期（默认借阅后30天）',
    actual_return_date DATETIME COMMENT '实际归还日期（未还则为NULL）',
    renew_count INT NOT NULL DEFAULT 0 COMMENT '续借次数（最多1次）',
    status ENUM('借出','已还','逾期') DEFAULT '借出' COMMENT '借阅状态',
    PRIMARY KEY (record_id),
    -- 外键关联：删除读者/图书时，先删除对应的借阅记录
    FOREIGN KEY (reader_id) REFERENCES readers(reader_id) ON DELETE CASCADE,
    FOREIGN KEY (book_id) REFERENCES books(book_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='借阅记录表';

-- 创建系统操作日志表（修正staff_id字段类型为INT，与staff表匹配）
CREATE TABLE IF NOT EXISTS operation_logs (
    log_id INT PRIMARY KEY AUTO_INCREMENT COMMENT '日志唯一编号（主键，自增）',
    staff_id INT NOT NULL COMMENT '操作人编号（关联staff表）', -- 关键修正：从VARCHAR(50)改为INT
    operation_type ENUM('新增', '修改', '删除', '查询', '导出') NOT NULL COMMENT '操作类型',
    operation_table VARCHAR(50) NOT NULL COMMENT '操作对应的数据库表名',
    operation_content TEXT NOT NULL COMMENT '操作详情描述',
    operation_time DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作执行时间',
    ip_address VARCHAR(50) DEFAULT NULL COMMENT '操作设备IP地址',
    -- 外键关联staff表（确保staff表已存在）
    CONSTRAINT fk_operation_logs_staff FOREIGN KEY (staff_id) REFERENCES staff(staff_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='系统操作日志表';

-- 1. 插入图书分类
INSERT INTO categories (name, description) VALUES
('科幻小说', '科幻题材的小说'),
('历史书籍', '历史相关的书籍'),
('计算机技术', '编程/数据库等技术书籍');

-- 补充常见图书分类（category_id会自动自增，比如4、5、6...）
INSERT INTO categories (name) VALUES
('中国文学'),    -- category_id=4
('外国文学'),    -- category_id=5
('艺术学'),      -- category_id=6
('经济学'),      -- category_id=7
('管理学'),      -- category_id=8
('少儿读物');    -- category_id=9

-- 2. 插入读者（卡号STU001/TEA001，方便测试）
INSERT INTO readers (name, phone, id_card, gender, reader_type, card_number, max_borrow_count) VALUES
('张三', '13800138000', '110101200001011234', '男', '学生', 'STU001', 5),
('李四', '13900139000', '110101199001011234', '女', '教师', 'TEA001', 10),
('王五', '13700137000', '110101198001011234', '男', '社会人士', 'SOC001', 8);

-- 3. 插入图书（三体/MySQL必知必会等，方便测试借阅）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies) VALUES
('9787536692930', '三体', '刘慈欣', '重庆出版社', '2008-01-01', 1, 'A区1架', 5, 5),
('9787115230224', 'MySQL必知必会', 'Ben Forta', '人民邮电出版社', '2010-01-01', 3, 'B区2架', 3, 3),
('9787020002700', '史记', '司马迁', '人民文学出版社', '1998-01-01', 2, 'C区3架', 2, 2);

-- 中国文学（category_id=4）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787020164843', '平凡的世界', '路遥', '人民文学出版社', '2021-04-01', 4, 'D区1架', 10, 8, '在馆'),
('9787506365437', '活着', '余华', '作家出版社', '2012-08-01', 4, 'D区2架', 12, 10, '在馆'),
('9787020056103', '骆驼祥子', '老舍', '人民文学出版社', '2004-05-01', 4, 'D区3架', 8, 8, '在馆'),
('9787020002207', '朝花夕拾', '鲁迅', '人民文学出版社', '1981-09-01', 4, 'D区4架', 6, 5, '在馆');

-- 外国文学（category_id=5）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787544253994', '追风筝的人', '卡勒德·胡赛尼', '南海出版公司', '2010-04-01', 5, 'E区1架', 9, 7, '在馆'),
('9787544724512', '小王子', '安托万·德·圣-埃克苏佩里', '译林出版社', '2013-03-01', 5, 'E区2架', 15, 13, '在馆'),
('9787020133088', '哈利·波特与魔法石', 'J.K.罗琳', '人民文学出版社', '2018-10-01', 5, 'E区3架', 20, 5, '借出'),
('9787532749905', '傲慢与偏见', '简·奥斯汀', '上海译文出版社', '2009-07-01', 5, 'E区4架', 7, 6, '在馆');

-- 艺术学（category_id=6）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787549400568', '艺术的故事', '贡布里希', '广西美术出版社', '2008-04-01', 6, 'F区1架', 8, 7, '在馆'),
('9787508694862', '梵高传', '史蒂文·奈菲', '中信出版社', '2019-01-01', 6, 'F区2架', 5, 4, '在馆'),
('9787550325868', '中国美术史', '洪再新', '中国美术学院出版社', '2021-08-01', 6, 'F区3架', 4, 3, '在馆');

-- 经济学（category_id=7）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787301326347', '经济学原理（曼昆）', 'N·格里高利·曼昆', '北京大学出版社', '2021-09-01', 7, 'G区1架', 10, 8, '在馆'),
('9787100091800', '国富论', '亚当·斯密', '商务印书馆', '2014-05-01', 7, 'G区2架', 6, 2, '借出'),
('9787220108292', '牛奶可乐经济学', '罗伯特·弗兰克', '四川人民出版社', '2017-11-01', 7, 'G区3架', 12, 10, '在馆');

-- 管理学（category_id=8）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787111644918', '卓有成效的管理者', '彼得·德鲁克', '机械工业出版社', '2021-06-01', 8, 'H区1架', 7, 5, '在馆'),
('9787111546087', '管理学（罗宾斯）', '斯蒂芬·罗宾斯', '机械工业出版社', '2017-12-01', 8, 'H区2架', 8, 7, '在馆'),
('9787508647357', '精益创业', '埃里克·莱斯', '中信出版社', '2012-08-01', 8, 'H区3架', 9, 8, '在馆');

-- 少儿读物（category_id=9）
INSERT INTO books (isbn, title, author, publisher, publish_date, category_id, location, total_copies, available_copies, status) VALUES
('9787533260306', '夏洛的网', 'E·B·怀特', '上海译文出版社', '2004-05-01', 9, 'I区1架', 15, 12, '在馆'),
('9787539138080', '不一样的卡梅拉', '克利斯提昂·约里波瓦', '二十一世纪出版社', '2006-09-01', 9, 'I区2架', 20, 18, '在馆'),
('9787513342249', '小猪唏哩呼噜', '孙幼军', '新蕾出版社', '2020-01-01', 9, 'I区3架', 18, 15, '借出');

-- 4. 插入工作人员（账号admin/operator，密码默认123456）
INSERT INTO staff (username, password, name, gender, phone, role) VALUES
('admin', '123456', '管理员小张', '男', '13600136000', '管理员'),
('operator', '123456', '馆员小李', '女', '13500135000', '普通馆员');

-- 5. 插入测试借阅记录（张三借了三体，应还日期30天后）
INSERT INTO borrow_records (reader_id, book_id, due_date) VALUES
(1, 1, DATE_ADD(NOW(), INTERVAL 30 DAY));
-- 同步减少图书可用库存
UPDATE books SET available_copies = available_copies - 1 WHERE book_id = 1;