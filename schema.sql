CREATE SCHEMA private;

CREATE SCHEMA meta;

CREATE SCHEMA bets;
CREATE EXTENSION "uuid-ossp";

CREATE OR REPLACE FUNCTION private.UTC()
RETURNS timestamp AS
$$
BEGIN
    RETURN timezone('UTC', NOW());
END;
$$ LANGUAGE plpgsql;

create table private.Users (
    RowId serial primary key,
    UserId UUID not null default uuid_generate_v1mc(),
    DisplayName varchar(26) unique not null,
    Username varchar(26) unique not null,
    Password BYTEA not null,
    SaltIv BYTEA not null,
    AccountCreationTime timestamp not null default UTC(),
    Email VARCHAR(64) not null,
    IdVerified bool not null
);

create table private.UserLoginEvents (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    LoginTime timestamp not null default UTC(),
    IpAddress inet not null,
    RequestHeader Text not null
);

create table private.UserDepositEvent (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    TimeStarted timestamp not null default UTC(),
    RecievingAddress varchar(256) not null,
    CoinType Varchar(12) not null,
    PriceUsdATOTS decimal not null,
    ValueATOTS decimal,
    DepositAmount decimal not null,
    ResultGems decimal not null,
    Finished bool not null default false,
    Expired bool not null default false,
    TimeEnded timestamp null
);

create table private.UserGemBalanceChange (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    Gems decimal not null,
    EventCause decimal not null,
    EventCauseTable varchar(64) not null,
    CONSTRAINT DuplicationPrevention UNIQUE (EventCause, EventCauseTable)
);

create table private.WithdrawalTargets (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    Type varchar(32),
    TimeAdded timestamp not null default UTC(),
    CreditCardBlob BYTEA,
    CreditCardBlobIv BYTEA,
    CryptoAddress varchar(256),
    CONSTRAINT DuplicateAddressPrevention UNIQUE (CryptoAddress, UserRowId)
);

create table private.UserWithdrawalEvent (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    WithdrawalTarget int references private.WithdrawalTargets (RowId) not null,
    Time timestamp not null default UTC(),
    IsComplete bool not null default false,
    IsActive bool not null default true,
    TotalGems decimal not null,
    GroupingStratagy varchar(16) not null,
    ConfTarget Decimal default 6,
    PriceUsdATOTS decimal not null
);

create table private.BisqPrice (
    RowId SERIAL PRIMARY KEY,
    Price decimal not null,
    Time timestamp not null default UTC(),
    CoinType varchar(12) not null
);

create table private.IndexPrice (
    RowId SERIAL PRIMARY KEY,
    Price decimal not null,
    Time timestamp not null default UTC(),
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
            ugbc.UserRowId = ud.RowId
    ) AS Gems
FROM
    private.users as ud;

create table meta.ConfigTable (GemToBtc decimal not null);

create table private.TransactionData (
    RowId SERIAL PRIMARY KEY,
    Time TIMESTAMP not null default UTC(),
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
    -- Represents the value loss
    ValueUsd decimal not null,
    FeeValueUsd decimal not null,
    -- represents the change between wehn it was processed and when it went out
    ValueUsdAtGeneration decimal not null,
    TransactionId int references private.TransactionData (RowId),
    CONSTRAINT DuplicateWithdrawalPrevention UNIQUE (WithdrawalEventId),
    CONSTRAINT EnforceCryptoPurity Check (
        (
            (
                CoinValue is NOT NULl
                and TransactionId is not null
                and CoinType is not null
            )
            or (
                CoinValue IS NULL
                and TransactionId is Null
                and CoinType is null
            )
        )
    )
);

CREATE VIEW private.TransactionAggregate AS (
    SELECT
        we.UserRowId,
        CoinType,
        CoinValue,
        TotalGems,
        ValueUsd,
        ValueUsdAtGeneration,
        Fee,
        FeeValueUsd,
        (ot.PriceUsdATOTS) As PriceUsdCurrent,
        (we.PriceUsdATOTS) as PriceUsdOld
    FROM
        private.outgoingtransaction as ot
        JOIN private.userwithdrawalevent AS we ON withdrawaleventid = we.rowid
        JOIN private.withdrawaltargets AS wt ON wt.rowid = we.withdrawaltarget
        JOIN private.transactiondata AS td ON td.rowid = transactionid
        JOIN private.Users AS users ON users.rowId = we.userRowId

);

create table bets.Match (
    RowId SERIAL PRIMARY KEY,
    TimeCreated TIMESTAMP not null default UTC(),
    IsComplete bool not null default false,
    Options varchar(64)[] not null,
    NumOfOptions Integer not null,
    TimeEnded timestamp,
    CommissionPercent decimal,
    CONSTRAINT CheckLength Check (
        array_length(Options, 1) = NumOfOptions
    )
);

create table bets.Pots(
    RowId SERIAL PRIMARY KEY,
    MatchId int references bets.Match (RowId) not null,
    UserRowId Integer references private.Users (RowId) not null,
    ChoiceIndex int,
    GemsBet Decimal,
    CONSTRAINT PositiveGems Check (
        GemsBet > 1
    ),
);

create table bets.MatchResult(
    RowId SERIAL PRIMARY KEY,
    MatchId int references bets.Match (RowId) not null,
    LargestBetter Integer references private.Users (RowId) not null,
    TotalGemsBet decimal not null,
    TotalBetters decimal not null,
    AveragePerBetter decimal not null,
    GemsBetPerHourOpen decimal not null,
    TotalGemsBetByCatagory decimal not null
);
-- select ChoiceId from bets.Match where MatchId = ? and UserId = ? LIMIT 1;
--create table bets.PotRegistry(
--    RowId SERIAL PRIMARY KEY,
 --   UserRowId Integer references private.Users (RowId) not null,
  --  MatchId int references bets.Match (RowId) not null,
   -- ChoiceIndex int
--)
