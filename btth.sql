SET SQL_SAFE_UPDATES = false;
DROP DATABASE IF EXISTS test;
CREATE DATABASE test;
USE test;

CREATE TABLE users(
    user_id INT PRIMARY KEY AUTO_INCREMENT,
    username VARCHAR(50) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE posts(
    post_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    content TEXT NOT NULL,
    like_count INT DEFAULT 0,
    comment_count INT DEFAULT 0,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE comments(
    comment_id INT PRIMARY KEY AUTO_INCREMENT,
    post_id INT,
    user_id INT,
    content TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE friends(
    friendship_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    friend_id INT,
    status VARCHAR(20) CHECK(status IN ('pending', 'accepted')),
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (friend_id) REFERENCES users(user_id) ON DELETE CASCADE,
    UNIQUE(user_id,friend_id)
);

CREATE TABLE likes(
    like_id INT PRIMARY KEY AUTO_INCREMENT,
    user_id INT,
    post_id INT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (post_id) REFERENCES posts(post_id) ON DELETE CASCADE,
    UNIQUE (user_id, post_id)
);

-- USERS
INSERT INTO users(username, password, email) VALUES
('alice', 'pass123', 'alice@gmail.com'),
('bob', 'pass123', 'bob@gmail.com'),
('charlie', 'pass123', 'charlie@gmail.com'),
('david', 'pass123', 'david@gmail.com'),
('emma', 'pass123', 'emma@gmail.com');

-- POSTS
INSERT INTO posts(user_id, content, like_count, comment_count) VALUES
(1, 'Hello everyone!', 2, 2),
(2, 'My first post', 1, 1),
(3, 'Learning MySQL is fun', 3, 2),
(1, 'Today is a good day', 1, 0),
(4, 'Backend development is interesting', 0, 1);

-- COMMENTS
INSERT INTO comments(post_id, user_id, content) VALUES
(1, 2, 'Nice post!'),
(1, 3, 'Welcome!'),
(2, 1, 'Good luck!'),
(3, 4, 'True!'),
(3, 5, 'I agree'),
(5, 2, 'Sounds cool');

-- FRIENDS
INSERT INTO friends(user_id, friend_id, status) VALUES
(1, 2, 'accepted'),
(1, 3, 'accepted'),
(2, 3, 'pending'),
(4, 5, 'accepted'),
(2, 5, 'pending');

-- LIKES
INSERT INTO likes(user_id, post_id) VALUES
(1, 2),
(2, 1),
(3, 1),
(4, 3),
(5, 3),
(1, 3),
(2, 4);

SET autocommit = 0;

-- cn1
CREATE VIEW view_user_info AS 
SELECT user_id, username, email, created_at
FROM users;

SELECT * FROM view_user_info;

-- cn2
DELIMITER //
CREATE PROCEDURE sp_add_user(IN p_username varchar(50),IN p_password varchar(255),IN p_email varchar(100))
BEGIN
	DECLARE isDuplicate bool;
    
    SELECT 1
    INTO isDuplicate
    FROM users
    WHERE p_email = email;
    
    IF isDuplicate THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Email bị trùng!";
	END IF;
    
    INSERT INTO users
    VALUES(p_username, p_password, p_email);
END //
DELIMITER ;

-- cn3

DELIMITER //
CREATE TRIGGER tg_after_comment_insert
AFTER INSERT
ON comments
FOR EACH ROW

BEGIN
	UPDATE posts
    SET comment_count = comment_count + 1
    WHERE new.post_id = post_id;
END//

CREATE TRIGGER tg_after_comment_delete
AFTER DELETE
ON comments
FOR EACH ROW

BEGIN
	UPDATE posts
    SET comment_count = comment_count - 1
    WHERE old.post_id = post_id;
END//

CREATE TRIGGER tg_after_like_insert
AFTER INSERT
ON likes
FOR EACH ROW

BEGIN
	UPDATE posts
    SET like_count = like_count + 1
    WHERE new.post_id = post_id;
END//

CREATE TRIGGER tg_after_like_delete
AFTER DELETE
ON likes
FOR EACH ROW

BEGIN
	UPDATE posts
    SET like_count = like_count - 1
    WHERE old.post_id = post_id;
END//
DELIMITER ;

-- cn4
DELIMITER //
CREATE PROCEDURE sp_user_activity_report()
BEGIN
	SELECT us.user_id,us.username,COUNT(us.user_id),COUNT(com.user_id),COUNT(lik.user_id)
    FROM users us
    LEFT JOIN posts pos ON us.user_id = us.user_id
    LEFT JOIN comments com ON com.user_id = us.user_id
    LEFT JOIN likes lik ON lik.user_id = us.user_id
    GROUP BY us.user_id;
END //
DELIMITER ;

CALL sp_user_activity_report();

-- cn5
DELIMITER //
CREATE PROCEDURE sp_delete_user(IN delete_user_id_in INT)
BEGIN
	DELETE FROM users
    WHERE delete_user_id_in = user_id;
END //
DELIMITER ;

-- cn6

DELIMITER //
CREATE PROCEDURE tg_before_friend_insert(IN user_id_friend_add_in INT,IN user_id_friend_target_in INT)
BEGIN
	DECLARE isMissingData bool;
    DECLARE First_user_id INT;
    DECLARE Second_user_id INT;
    DECLARE v_friendShip_id INT;
    
    SET isMissingData = isMissingData OR (isMissingData NOT IN (SELECT user_id FROM users WHERE user_id = user_id_friend_add_in));
    SET isMissingData = isMissingData OR (isMissingData NOT IN (SELECT user_id FROM users WHERE user_id = user_id_friend_target_in));
    IF isMissingData THEN
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = "Dữ liệu bị thiếu";
    END IF;
    
    IF user_id_friend_add_in > user_id_friend_target_in THEN
		SET First_user_id = user_id_friend_add_in;
        SET Second_user_id = Second_user_id;
	ELSE
		SET First_user_id = Second_user_id;
        SET Second_user_id = user_id_friend_add_in;
    END IF;
    
    SET v_friendShip_id = (SELECT friendship_id FROM friends WHERE user_id = First_user_id AND friend_id = Second_user_id);
    IF v_friendShip_id THEN
		IF(SELECT status FROM friends WHERE friendship_id = v_friendShip_id) = "pending" THEN
			UPDATE friends
            SET status = "accepted"
            WHERE friendship_id = v_friendShip_id;
        END IF;
	ELSE
		INSERT INTO friends(user_id,friend_id,status)
        VALUES(First_user_id,Second_user_id,"pending");
    END iF;
END//
DELIMITER ;