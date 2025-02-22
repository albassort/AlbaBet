CREATE TABLE IF NOT EXISTS DatabaseBackup (
    BackupTime default current_timestamp not null,
    Backup blob not null
);

CREATE TRIGGER if not exists AutoDelete 
AFTER INSERT ON DatabaseBackup 
BEGIN
    DELETE FROM DatabaseBackup 
    WHERE rowid = (
        SELECT rowid FROM DatabaseBackup 
        ORDER BY rowid ASC 
        LIMIT 1
    )
    AND (SELECT COUNT(*) FROM DatabaseBackup) > 10;
    VACUUM;
END;
