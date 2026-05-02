CREATE TABLE `author` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `name` VARCHAR(255) NOT NULL,
  `birthday` DATE NOT NULL,
  `bio` TEXT NOT NULL,
  `imageUrl` VARCHAR(500) DEFAULT NULL,
  `createdAt` DATE NOT NULL,
  `updatedAt` DATE NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

CREATE TABLE `book` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `title` VARCHAR(255) NOT NULL,
  `releaseDate` DATE NOT NULL,
  `description` TEXT NOT NULL,
  `pages` INT NOT NULL,
  `imageUrl` VARCHAR(500) DEFAULT NULL,
  `createdAt` DATE NOT NULL,
  `updatedAt` DATE NOT NULL,
  `authorId` INT DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_book_author_id` (`authorId`),
  CONSTRAINT `fk_book_author`
    FOREIGN KEY (`authorId`)
    REFERENCES `author` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
