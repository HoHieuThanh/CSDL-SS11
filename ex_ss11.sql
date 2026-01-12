use social_network_pro;
delimiter //
create procedure get100()
begin
	select * from notifications limit 100;
end //
call get100();
drop procedure if exists get100;

delimiter //
create procedure sumAB(a int, b int, out sum int)
begin
	set sum = a + b;
end //

call sumAB(2,4,@result);
select @result

-- 1. Lấy danh sách người dùng theo phân trang
delimiter //
create procedure getUserListByLimit(page_number int, page_size int)
begin
	declare os int;
	set os = (page_number - 1) * page_size; 
	select full_name from users
    limit page_size offset os; 
end //
call getUserListByLimit(2, 5);
drop procedure if exists getUserListByLimit; 

-- 2. Thêm mới 1 người dùng
delimiter //
create procedure addNewUser(user_id int,username varchar(50) ,full_name varchar(100),gender enum('Nam','Nữ'), email varchar(100), password varchar(100), birthdate date, hometown varchar(100), created_at datetime)
begin
	insert into users values
    (user_id, username,full_name,gender,email,password,birthdate,hometown,created_at);
end //
call addNewUser(111, 'zen', 'le van zen', 'Nam', 'nam@gamil.com', '1234567', '2000-10-20', 'Hà Nội', now());

-- 3. Chỉnh sửa người dùng theo id
delimiter //
create procedure updateUser(u_user_id int,u_username varchar(50) ,u_full_name varchar(100),u_gender enum('Nam','Nữ'), u_email varchar(100), u_password varchar(100), u_birthdate date, u_hometown varchar(100))
begin
	update users
    set username = u_username, full_name = u_full_name, gender = u_gender, email = u_email, password=u_password, birthdate=u_birthdate, hometown=u_hometown
    where user_id = u_user_id;
end //
call updateUser(1, 'aen', 'le van aen', 'Nam', 'aen@gamil.com', '1234567', '2000-10-20', 'Hà Nội');

-- 4. Xóa 1 người dùng
delimiter //
create procedure deleteUser(user_id_in int)
begin
	delete from users
    where user_id = user_id_in;
end //
call deleteUser(111);


-- =======================================================================
-- EX1
delimiter //
create procedure getUserPostById(p_user_id int)
begin
	select post_id,content,created_at from posts
    where user_id = p_user_id;
end //
call getUserPostById(2);
drop procedure getUserPostById; 

-- EX2
delimiter //
create procedure totalLikes(IN p_post_id int, OUT total_likes int)
begin
	SELECT COUNT(*) INTO total_likes 
    FROM likes
    WHERE post_id = p_post_id;
end //
call totalLikes(101, @total_likes);
SELECT @total_likes;
drop procedure totalLikes;

-- EX3
DELIMITER //

CREATE PROCEDURE CalculateBonusPoints(
    IN p_user_id INT, 
    INOUT p_bonus_points INT
)
BEGIN
    DECLARE v_post_count INT DEFAULT 0;

    -- 1. Đếm số lượng bài viết của user
    SELECT COUNT(*) INTO v_post_count 
    FROM posts 
    WHERE user_id = p_user_id;

    -- 2. Kiểm tra điều kiện và cộng điểm vào tham số INOUT
    IF v_post_count >= 20 THEN
        SET p_bonus_points = p_bonus_points + 100;
    ELSEIF v_post_count >= 10 THEN
        SET p_bonus_points = p_bonus_points + 50;
    END IF;
    
    -- Nếu < 10 bài viết, p_bonus_points giữ nguyên giá trị ban đầu
END //
CALL CalculateBonusPoints(1, 100);
SELECT @current_bonus;
DROP PROCEDURE IF EXISTS CalculateBonusPoints;

-- EX4
DELIMITER //

CREATE PROCEDURE CreatePostWithValidation(
    IN p_user_id INT, 
    IN p_content TEXT, 
    OUT result_message VARCHAR(255)
)
BEGIN
    -- Kiểm tra độ dài nội dung
    IF CHAR_LENGTH(p_content) < 5 THEN
        SET result_message = 'Nội dung quá ngắn (tối thiểu 5 ký tự)';
    ELSE
        -- Nếu hợp lệ thì thực hiện Insert
        INSERT INTO posts (user_id, content, created_at)
        VALUES (p_user_id, p_content, NOW());
        
        SET result_message = 'Thêm bài viết thành công';
    END IF;
END //

CALL CreatePostWithValidation(1, 'Học SQL thật là thú vị!', @msg1);
SELECT @msg1;
-- Kết quả: "Thêm bài viết thành công"

CALL CreatePostWithValidation(1, 'Hi', @msg2);
SELECT @msg2;
-- Kết quả: "Nội dung quá ngắn (tối thiểu 5 ký tự)"

DROP PROCEDURE IF EXISTS CreatePostWithValidation;

-- EX5
DELIMITER //

CREATE PROCEDURE CalculateUserActivityScore(
    IN p_user_id INT, 
    OUT activity_score INT, 
    OUT activity_level VARCHAR(50)
)
BEGIN
    DECLARE v_post_count INT DEFAULT 0;
    DECLARE v_comment_count INT DEFAULT 0;
    DECLARE v_like_received_count INT DEFAULT 0;

    -- 1. Đếm số lượng bài viết của user (+10đ mỗi bài)
    SELECT COUNT(*) INTO v_post_count 
    FROM posts 
    WHERE user_id = p_user_id;

    -- 2. Đếm số lượng bình luận của user (+5đ mỗi cmt)
    SELECT COUNT(*) INTO v_comment_count 
    FROM comments 
    WHERE user_id = p_user_id;

    -- 3. Đếm số lượng LIKE mà các bài viết của user này nhận được (+3đ mỗi like)
    SELECT COUNT(l.like_id) INTO v_like_received_count
    FROM likes l
    JOIN posts p ON l.post_id = p.post_id
    WHERE p.user_id = p_user_id;

    -- 4. Tính tổng điểm
    SET activity_score = (v_post_count * 10) + (v_comment_count * 5) + (v_like_received_count * 3);

    -- 5. Phân loại bằng CASE
    SET activity_level = CASE 
        WHEN activity_score > 500 THEN 'Rất tích cực'
        WHEN activity_score BETWEEN 200 AND 500 THEN 'Tích cực'
        ELSE 'Bình thường'
    END;
END //
CALL CalculateUserActivityScore(1, @score, @level);

SELECT 
    full_name, 
    @score, 
    @level
FROM users 
WHERE user_id = 1;

DROP PROCEDURE IF EXISTS CalculateUserActivityScore;

-- EX6
DELIMITER //

CREATE PROCEDURE NotifyFriendsOnNewPost(
    IN p_user_id INT,
    IN p_content TEXT
)
BEGIN
    DECLARE v_full_name VARCHAR(100);
    DECLARE v_friend_id INT;
    DECLARE done INT DEFAULT FALSE;
    
    -- Khai báo Cursor để lấy danh sách bạn bè (Accepted) ở cả 2 chiều
    DECLARE friend_cursor CURSOR FOR 
        SELECT friend_id FROM friends WHERE user_id = p_user_id AND status = 'accepted'
        UNION
        SELECT user_id FROM friends WHERE friend_id = p_user_id AND status = 'accepted';
        
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET done = TRUE;

    -- 1. Thêm bài viết mới
    INSERT INTO posts (user_id, content, created_at)
    VALUES (p_user_id, p_content, NOW());

    -- 2. Lấy tên người đăng để làm nội dung thông báo
    SELECT full_name INTO v_full_name FROM users WHERE user_id = p_user_id;

    -- 3. Mở Cursor và duyệt danh sách bạn bè
    OPEN friend_cursor;

    read_loop: LOOP
        FETCH friend_cursor INTO v_friend_id;
        IF done THEN
            LEAVE read_loop;
        END IF;

        -- 4. Chèn thông báo cho từng bạn bè
        INSERT INTO notifications (user_id, type, content, is_read, created_at)
        VALUES (
            v_friend_id, 
            'new_post', 
            CONCAT(v_full_name, ' đã đăng một bài viết mới'), 
            0, 
            NOW()
        );
    END LOOP;

    CLOSE friend_cursor;
    
    SELECT 'Bài viết đã đăng và thông báo đã được gửi thành công' AS result;
END //

CALL NotifyFriendsOnNewPost(1, 'Mình đang học SQL.');

SELECT n.*, u.username AS receiver_name
FROM notifications n
JOIN users u ON n.user_id = u.user_id
WHERE n.type = 'new_post' 
  AND n.content LIKE (SELECT CONCAT(full_name, '%') FROM users WHERE user_id = 1)
ORDER BY n.created_at DESC;

DROP PROCEDURE IF EXISTS NotifyFriendsOnNewPost;