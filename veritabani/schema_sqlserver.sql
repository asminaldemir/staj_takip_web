-- =====================================================
-- Staj Takip Web Sitesi - Veritabanı Oluşturma Betiği
-- Microsoft SQL Server (SQL Server Management Studio) için
-- SSMS'te açıp Execute (F5) ile çalıştırın.
-- =====================================================

-- 1) Veritabanını oluştur (yoksa). Turkish_CI_AS = Türkçe karakter ve sıralama desteği
IF DB_ID('staj_takip_db') IS NULL
    CREATE DATABASE staj_takip_db COLLATE Turkish_CI_AS;
GO

USE staj_takip_db;
GO

-- Betik tekrar çalıştırılırsa eski tablolar silinip yeniden kurulur.
-- (Sıra önemli: önce başka tabloya bağlı olanlar silinir.)
DROP TABLE IF EXISTS Approvals;
DROP TABLE IF EXISTS DailyLogs;
DROP TABLE IF EXISTS Internships;
DROP TABLE IF EXISTS Users;
GO

-- -----------------------------------------------------
-- 2) Users: Sisteme giren herkes (öğrenci, hoca, kurum yetkilisi)
-- -----------------------------------------------------
CREATE TABLE Users (
    UserId        INT IDENTITY(1,1) PRIMARY KEY,          -- otomatik artan numara (1, 2, 3...)
    FullName      NVARCHAR(100) NOT NULL,
    Email         NVARCHAR(150) NOT NULL UNIQUE,          -- aynı e-postayla iki kayıt olmasın
    PasswordHash  NVARCHAR(255) NOT NULL,                 -- şifrenin kendisi değil, şifrelenmiş hâli
    Role          NVARCHAR(20)  NOT NULL
                  CHECK (Role IN ('Ogrenci', 'Akademisyen', 'KurumYetkilisi')),
    StudentNo     NVARCHAR(20)  NULL,                     -- sadece öğrenciler için dolu
    CreatedAt     DATETIME2     NOT NULL DEFAULT GETDATE()
);
GO

-- -----------------------------------------------------
-- 3) Internships: Staj başvuruları
-- -----------------------------------------------------
CREATE TABLE Internships (
    InternshipId       INT IDENTITY(1,1) PRIMARY KEY,
    StudentId          INT NOT NULL,                      -- başvuruyu yapan öğrenci
    AcademicAdvisorId  INT NULL,                          -- danışman hoca
    CompanyOfficerId   INT NULL,                          -- kurumdaki yetkili
    CompanyName        NVARCHAR(150) NOT NULL,
    Department         NVARCHAR(100) NULL,
    StartDate          DATE NOT NULL,
    EndDate            DATE NOT NULL,
    Status             NVARCHAR(20) NOT NULL DEFAULT 'Beklemede'
                       CHECK (Status IN ('Beklemede', 'Onaylandi', 'Reddedildi', 'Tamamlandi')),
    CreatedAt          DATETIME2 NOT NULL DEFAULT GETDATE(),

    CONSTRAINT fk_internship_student FOREIGN KEY (StudentId)         REFERENCES Users(UserId),
    CONSTRAINT fk_internship_advisor FOREIGN KEY (AcademicAdvisorId) REFERENCES Users(UserId),
    CONSTRAINT fk_internship_officer FOREIGN KEY (CompanyOfficerId)  REFERENCES Users(UserId)
);
GO

-- -----------------------------------------------------
-- 4) DailyLogs: Günlük staj defteri
-- -----------------------------------------------------
CREATE TABLE DailyLogs (
    LogId          INT IDENTITY(1,1) PRIMARY KEY,
    InternshipId   INT NOT NULL,                          -- hangi staja ait
    LogDate        DATE NOT NULL,
    Content        NVARCHAR(MAX) NOT NULL,                -- o gün yapılanlar (uzun yazı)
    HoursWorked    DECIMAL(4,1) NOT NULL DEFAULT 8.0,
    CreatedAt      DATETIME2 NOT NULL DEFAULT GETDATE(),

    CONSTRAINT fk_log_internship FOREIGN KEY (InternshipId)
        REFERENCES Internships(InternshipId) ON DELETE CASCADE,  -- staj silinirse günlükleri de silinir
    CONSTRAINT uq_log_per_day UNIQUE (InternshipId, LogDate)     -- aynı güne iki kayıt girilemez
);
GO

-- -----------------------------------------------------
-- 5) Approvals: Onaylar (başvuru onayı veya günlük kaydı onayı)
-- -----------------------------------------------------
CREATE TABLE Approvals (
    ApprovalId     INT IDENTITY(1,1) PRIMARY KEY,
    InternshipId   INT NOT NULL,                          -- hangi staj
    LogId          INT NULL,                              -- günlük onayıysa dolu, başvuru onayıysa boş
    ApproverId     INT NOT NULL,                          -- onaylayan kişi (hoca veya kurum yetkilisi)
    Status         NVARCHAR(20) NOT NULL
                   CHECK (Status IN ('Onaylandi', 'Reddedildi')),
    Comment        NVARCHAR(MAX) NULL,
    DecidedAt      DATETIME2 NOT NULL DEFAULT GETDATE(),

    CONSTRAINT fk_approval_internship FOREIGN KEY (InternshipId)
        REFERENCES Internships(InternshipId) ON DELETE CASCADE,
    -- Not: SQL Server aynı kayda iki farklı yoldan "zincirleme silme" izin vermez,
    -- bu yüzden bu bağlantıda ON DELETE CASCADE kullanılmadı.
    CONSTRAINT fk_approval_log FOREIGN KEY (LogId)
        REFERENCES DailyLogs(LogId),
    CONSTRAINT fk_approval_user FOREIGN KEY (ApproverId)
        REFERENCES Users(UserId)
);
GO

-- -----------------------------------------------------
-- 6) Deneme verileri (test için; istemezseniz bu kısmı silebilirsiniz)
--    Türkçe karakterli yazıların başındaki N harfi önemlidir.
-- -----------------------------------------------------
INSERT INTO Users (FullName, Email, PasswordHash, Role, StudentNo) VALUES
    (N'Deneme Öğrenci',  N'ogrenci@universite.edu.tr', N'gecici-hash', 'Ogrenci',        N'250000001'),
    (N'Dr. Deneme Hoca', N'hoca@universite.edu.tr',    N'gecici-hash', 'Akademisyen',    NULL),
    (N'Deneme Yetkili',  N'yetkili@firma.com',         N'gecici-hash', 'KurumYetkilisi', NULL);

INSERT INTO Internships (StudentId, AcademicAdvisorId, CompanyOfficerId, CompanyName, Department, StartDate, EndDate)
VALUES (1, 2, 3, N'Örnek Yazılım A.Ş.', N'Yazılım Geliştirme', '2027-07-01', '2027-07-30');

INSERT INTO DailyLogs (InternshipId, LogDate, Content, HoursWorked) VALUES
    (1, '2027-07-01', N'Şirket tanıtımı yapıldı, geliştirme ortamı kuruldu.', 8.0),
    (1, '2027-07-02', N'Projenin veritabanı yapısı incelendi.', 8.0);

INSERT INTO Approvals (InternshipId, LogId, ApproverId, Status, Comment) VALUES
    (1, NULL, 2, 'Onaylandi', N'Staj başvurusu uygundur.'),
    (1, 1,    3, 'Onaylandi', NULL);
GO

-- Kontrol: tabloların içini görmek için
SELECT * FROM Users;
SELECT * FROM Internships;
SELECT * FROM DailyLogs;
SELECT * FROM Approvals;
