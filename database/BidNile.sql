-- =============================================
-- BidNile — Task 2: Database, Schemas, Tables
-- =============================================

USE master;
GO
-- للتجربة عندك بس: بيمسح النسخة القديمة لو موجودة
IF DB_ID('BidNile') IS NOT NULL
BEGIN
    ALTER DATABASE BidNile SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE BidNile;
END
GO

CREATE DATABASE BidNile;
GO
USE BidNile;
GO

-- ---------- Schemas ----------
CREATE SCHEMA Users;
GO
CREATE SCHEMA SupplyChain;
GO
CREATE SCHEMA Catalog;
GO
CREATE SCHEMA Sales;
GO

-- =============================================
-- SupplyChain
-- =============================================
CREATE TABLE SupplyChain.City
(
    CityId          INT IDENTITY(1,1)   NOT NULL,
    CityName        NVARCHAR(60)        NOT NULL,
    CountryCode     CHAR(2)             NOT NULL,

    CONSTRAINT PK_City                       PRIMARY KEY (CityId),
    CONSTRAINT UQ_City_CityName_CountryCode  UNIQUE (CityName, CountryCode),
    CONSTRAINT CK_City_CountryCode           CHECK (CountryCode IN ('EG', 'SA', 'AE'))
);
GO

CREATE TABLE SupplyChain.Warehouse
(
    WarehouseId      INT IDENTITY(1,1)  NOT NULL,
    WarehouseName    NVARCHAR(80)       NOT NULL,
    Capacity         INT                NOT NULL,
    Latitude         FLOAT              NOT NULL,
    Longitude        FLOAT              NOT NULL,
    CityId           INT                NOT NULL,
    ManagerId        UNIQUEIDENTIFIER   NOT NULL,
    ManagerStartDate DATE               NOT NULL,

    CONSTRAINT PK_Warehouse                PRIMARY KEY (WarehouseId),
    CONSTRAINT UQ_Warehouse_WarehouseName  UNIQUE (WarehouseName),
    CONSTRAINT UQ_Warehouse_ManagerId      UNIQUE (ManagerId),
    CONSTRAINT CK_Warehouse_Capacity       CHECK (Capacity > 0),
    CONSTRAINT CK_Warehouse_Latitude       CHECK (Latitude BETWEEN -90 AND 90),
    CONSTRAINT CK_Warehouse_Longitude      CHECK (Longitude BETWEEN -180 AND 180)
);
GO

-- =============================================
-- Users
-- =============================================
CREATE TABLE Users.Member
(
    MemberId     UNIQUEIDENTIFIER  NOT NULL
                 CONSTRAINT DF_Member_MemberId DEFAULT NEWID(),
    FullName     NVARCHAR(100)     NOT NULL,
    Email        VARCHAR(254)      NOT NULL,
    Mobile       VARCHAR(16)       NOT NULL,
    NationalId   VARCHAR(20)       NOT NULL,
    BirthDate    DATE              NOT NULL,
    IsVerified   BIT               NOT NULL
                 CONSTRAINT DF_Member_IsVerified DEFAULT 0,
    RegisteredAt DATETIME2(3)      NOT NULL
                 CONSTRAINT DF_Member_RegisteredAt DEFAULT SYSDATETIME(),
    CityId       INT               NOT NULL,
    InvitedById  UNIQUEIDENTIFIER  NULL,
    WarehouseId  INT               NULL,

    CONSTRAINT PK_Member             PRIMARY KEY (MemberId),
    CONSTRAINT UQ_Member_Email       UNIQUE (Email),
    CONSTRAINT UQ_Member_NationalId  UNIQUE (NationalId),
    CONSTRAINT CK_Member_BirthDate   CHECK (DATEDIFF(YEAR, BirthDate, GETDATE()) >= 18)
);
GO

CREATE TABLE Users.Wallet
(
    WalletId    INT IDENTITY(1,1)   NOT NULL,
    MemberId    UNIQUEIDENTIFIER    NOT NULL,
    Balance     DECIMAL(12,2)       NOT NULL
                CONSTRAINT DF_Wallet_Balance DEFAULT 0,
    HeldAmount  DECIMAL(12,2)       NOT NULL
                CONSTRAINT DF_Wallet_HeldAmount DEFAULT 0,
    Currency    CHAR(3)             NOT NULL
                CONSTRAINT DF_Wallet_Currency DEFAULT 'EGP',
    UpdatedAt   DATETIME2(3)        NOT NULL
                CONSTRAINT DF_Wallet_UpdatedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Wallet                     PRIMARY KEY (WalletId),
    CONSTRAINT UQ_Wallet_MemberId            UNIQUE (MemberId),
    CONSTRAINT CK_Wallet_Balance             CHECK (Balance >= 0),
    CONSTRAINT CK_Wallet_HeldAmount          CHECK (HeldAmount >= 0),
    CONSTRAINT CK_Wallet_HeldAmount_Balance  CHECK (Balance >= HeldAmount)
);
GO

-- =============================================
-- Catalog
-- =============================================
CREATE TABLE Catalog.Category
(
    CategoryCode  INT            NOT NULL,
    NameEn        VARCHAR(50)    NOT NULL,
    NameAr        NVARCHAR(50)   NULL,
    Commission    DECIMAL(4,2)   NOT NULL,
    ParentCode    INT            NULL,

    CONSTRAINT PK_Category             PRIMARY KEY (CategoryCode),
    CONSTRAINT UQ_Category_NameEn      UNIQUE (NameEn),
    CONSTRAINT CK_Category_Commission  CHECK (Commission BETWEEN 0 AND 30)
);
GO

CREATE TABLE Catalog.Item
(
    ItemId          INT IDENTITY(1,1)   NOT NULL,
    Title           NVARCHAR(150)       NOT NULL,
    Description     NVARCHAR(MAX)       NULL,
    ConditionScore  TINYINT             NOT NULL,
    -- Requires SQL Server 2025. Older versions: NVARCHAR(MAX) + CHECK (ISJSON(Specifications) = 1)
    Specifications  JSON                NOT NULL,
    SellerId        UNIQUEIDENTIFIER    NOT NULL,
    InspectorId     UNIQUEIDENTIFIER    NULL,
    CategoryCode    INT                 NOT NULL,
    WarehouseId     INT                 NULL,
    ListedAt        DATETIME2(3)        NOT NULL
                    CONSTRAINT DF_Item_ListedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_Item                       PRIMARY KEY (ItemId),
    CONSTRAINT CK_Item_ConditionScore        CHECK (ConditionScore BETWEEN 1 AND 10),
    CONSTRAINT CK_Item_SellerId_InspectorId  CHECK (SellerId <> InspectorId)
);
GO

CREATE TABLE Catalog.ItemPhoto
(
    ItemId    INT            NOT NULL,
    Position  TINYINT        NOT NULL,
    Url       VARCHAR(500)   NOT NULL,
    IsMain    BIT            NOT NULL
              CONSTRAINT DF_ItemPhoto_IsMain DEFAULT 0,

    CONSTRAINT PK_ItemPhoto           PRIMARY KEY (ItemId, Position),
    CONSTRAINT CK_ItemPhoto_Position  CHECK (Position BETWEEN 1 AND 20)
);
GO

-- =============================================
-- Sales
-- =============================================
CREATE TABLE Sales.Auction
(
    AuctionId      INT IDENTITY(1,1)   NOT NULL,
    ItemId         INT                 NOT NULL,
    StartingPrice  DECIMAL(12,2)       NOT NULL,
    ReservePrice   DECIMAL(12,2)       NULL,
    BidIncrement   DECIMAL(12,2)       NOT NULL
                   CONSTRAINT DF_Auction_BidIncrement DEFAULT 50,
    StartAt        DATETIMEOFFSET      NOT NULL,
    EndAt          DATETIMEOFFSET      NOT NULL,
    Status         VARCHAR(50)         NOT NULL
                   CONSTRAINT DF_Auction_Status DEFAULT 'Draft',

    CONSTRAINT PK_Auction                PRIMARY KEY (AuctionId),
    CONSTRAINT CK_Auction_StartingPrice  CHECK (StartingPrice > 0),
    CONSTRAINT CK_Auction_ReservePrice   CHECK (ReservePrice >= StartingPrice),
    CONSTRAINT CK_Auction_StartAt_EndAt  CHECK (EndAt > StartAt),
    CONSTRAINT CK_Auction_Status         CHECK (Status IN ('Draft', 'Live', 'Ended', 'Cancelled'))
);
GO

CREATE TABLE Sales.Bid
(
    BidId      BIGINT IDENTITY(1,1)  NOT NULL,
    Amount     DECIMAL(12,2)         NOT NULL,
    PlacedAt   DATETIME2(3)          NOT NULL
               CONSTRAINT DF_Bid_PlacedAt DEFAULT SYSDATETIME(),
    IpAddress  VARCHAR(45)           NOT NULL,
    MemberId   UNIQUEIDENTIFIER      NOT NULL,
    AuctionId  INT                   NOT NULL,

    CONSTRAINT PK_Bid                   PRIMARY KEY (BidId),
    CONSTRAINT UQ_Bid_AuctionId_Amount  UNIQUE (AuctionId, Amount),
    CONSTRAINT CK_Bid_Amount            CHECK (Amount > 0)
);
GO

CREATE TABLE Sales.AuctionFollower
(
    MemberId    UNIQUEIDENTIFIER  NOT NULL,
    AuctionId   INT               NOT NULL,
    FollowedAt  DATETIME2(3)      NOT NULL
                CONSTRAINT DF_AuctionFollower_FollowedAt DEFAULT SYSDATETIME(),

    CONSTRAINT PK_AuctionFollower  PRIMARY KEY (MemberId, AuctionId)
);
GO