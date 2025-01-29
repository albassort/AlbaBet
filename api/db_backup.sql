CREATE TABLE IF NOT EXISTS DatabaseBackup (
    BackupTime default current_timestamp not null,
    Backup blob not null
);
