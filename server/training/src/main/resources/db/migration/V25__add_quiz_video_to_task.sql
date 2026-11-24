-- A YouTube video shown before a task's quiz, stored as its canonical link
-- (https://www.youtube.com/watch?v=<11-character id>). NULL means no video.
-- Written only by QuizService, with the quiz; PUT /task/{id} leaves it alone.
--
-- `task` is @Audited and ddl-auto is 'none', so `task_aud` needs the same column
-- (see V15 and V23).
ALTER TABLE task ADD COLUMN quiz_video_url varchar(100);

ALTER TABLE task_aud ADD COLUMN quiz_video_url varchar(100);
