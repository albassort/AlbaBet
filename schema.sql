create table private.Users (
    UserId UUID primary key,
    DisplayName varchar(26) unique not null,
    Username varchar(26) not null,
    Password BYTEA not null,
    SaltIv BYTEA not null,
    AccountCreationTime timestamp not null default timezone ('UTC', NOW ()),
    Email VARCHAR(64) not null,
    IdVerified bool not null
);

create table private.UserLoginEvents (
    RowId SERIAL PRIMARY KEY,
    UserId UUID references private.Users (UserId) not null,
    LoginTime timestamp not null default timezone ('UTC', NOW ()),
    IpAddress inet not null,
    RequestHeader Text not null
);

create table private.UserDepositEvent (
    RowId SERIAL PRIMARY KEY,
    UserId UUID references private.Users (UserId) not null,
    TimeStarted timestamp not null default timezone ('UTC', NOW ()),
    RecievingAddress varchar(256) not null,
    CoinType Varchar(12) not null,
    PriceUsdATOTS decimal not null,
    DepositAmount decimal not null,
    ResultGems decimal not null,
    Finished bool not null default false,
    Expired bool not null default false,
    TimeEnded timestamp null
);

create table private.UserGemBalanceChange (
    RowId SERIAL PRIMARY KEY,
    UserId UUID references private.Users (UserId) not null,
    Gems decimal not null,
    EventCause decimal not null,
    EventCauseTable varchar(64) not null,
    CONSTRAINT DuplicationPrevention UNIQUE (EventCause, EventCauseTable)
);

create table private.WithdrawalTargets (
    RowId SERIAL PRIMARY KEY,
    UserId UUID references private.Users (UserId) not null,
    Type varchar(32),
    TimeAdded timestamp not null default timezone ('UTC', NOW ()),
    CreditCardBlob BYTEA,
    CreditCardBlobIv BYTEA,
    CryptoAddress varchar(256),
    CONSTRAINT DuplicateAddressPrevention UNIQUE (CryptoAddress, UserId)
);

create table private.UserWithdrawalEvent (
    RowId SERIAL PRIMARY KEY,
    UserId UUID references private.Users (UserId) not null,
    WithdrawalTarget int references private.WithdrawalTargets (RowId) not null,
    Time timestamp not null default timezone ('UTC', NOW ()),
    IsComplete bool not null default false,
    IsActive bool not null default true,
    TotalGems decimal not null,
    CryptoWithdrawalType varchar(16),
    ConfTargets Decimal,
    PriceUsdATOTS decimal not null
);

create table private.BisqPrice (
    RowId SERIAL PRIMARY KEY,
    Price decimal not null,
    Time timestamp not null default timezone ('UTC', NOW ()),
    CoinType varchar(12) not null
);

create table private.IndexPrice (
    RowId SERIAL PRIMARY KEY,
    Price decimal not null,
    Time timestamp not null default timezone ('UTC', NOW ()),
    CoinType varchar(12) not null,
    IndexUsed varchar(16) not null
);

Create View private.UserData as
SELECT
    *,
    (
        SELECT
            COALESCE(Sum(gems), 0)
        FROM
            private.usergembalancechange AS ugbc
        WHERE
            ugbc.userid = ud.userid
    ) AS Gems
FROM
    private.users as ud;

create table meta.ConfigTable (GemToBtc decimal not null);

create table private.TransactionData (
    RowId SERIAL PRIMARY KEY,
    Time TIMESTAMP not null default timezone ('UTC', NOW ()),
    Fee decimal not null,
    NumberOfOutputs decimal not null,
    Transaction JSON not null,
    Txid varchar(128) not null
);

create table private.OutgoingTransaction (
    RowId SERIAL PRIMARY KEY,
    WithdrawalEventId int references private.UserWithdrawalEvent (RowId) not null,
    -- should be calculated with a fresh price NOT with the price
    -- on the Withdrawal!
    PriceUsdATOTS decimal not null,
    CoinType varchar(12),
    CoinValue decimal,
    ValueUsd decimal not null,
    ValueUsdAtGeneration decimal not null,
    TransactionId int references private.TransactionData (RowId) not null,
    CONSTRAINT DuplicateWithdrawalPrevention UNIQUE (WithdrawalEventId)
);

SELECT
    *
FROM
    private.outgoingtransaction
    JOIN private.userwithdrawalevent AS we ON withdrawaleventid = we.rowid
    JOIN private.withdrawaltargets AS wt ON wt.rowid = we.withdrawaltarget
    JOIN private.transactiondata AS td ON td.rowid = transactionid;
