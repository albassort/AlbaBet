drop schema private cascade;
drop schema meta cascade;
drop schema bets cascade;
drop schema profiling cascade;
drop schema scraping cascade;
CREATE SCHEMA private;
CREATE SCHEMA meta;
CREATE SCHEMA bets;
create schema profiling;

create schema scraping;

CREATE EXTENSION "uuid-ossp";

CREATE OR REPLACE FUNCTION private.UTC()
RETURNS timestamp AS
$$
BEGIN
    RETURN timezone('UTC', NOW());
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION private.RAND(Max numeric)
RETURNS int AS
$$
BEGIN
    RETURN FLOOR(RANDOM() * Max) + 1;
END;
$$ LANGUAGE plpgsql;

create table profiling.GeneralProfile(
    RowId serial primary key,
    BlockName varchar(64) not null,
    TimeStart timestamp not null default UTC(),
    Params JSON,
    TimeEnd timestamp,
    successful bool default false,
    DiscordMessageSent bool not null,
    DiscordMessage text,
    DiscordChannel decimal,
    ExceptionText JSON,
);

create table private.Users (
    RowId serial primary key,
    UserId UUID not null default uuid_generate_v1mc(),
    DisplayName varchar(26) unique not null,
    Username varchar(26) unique not null,
    Password BYTEA not null,
    SaltIv BYTEA not null,
    AccountCreationTime timestamp not null default UTC(),
    Email VARCHAR(64) not null,
    IdVerified bool not null,
    IsActive bool not null default true,
    IsAdminProtected bool not null default false,
    PGPPubKey text,
    SpecialRoles varchar(8)[] not null default '{}',
    PromoCodesOwned varchar(16)[] not null default '{}',
    PromoCode varchar(16),
    Influencer bool default false not null,
    InfluencerLinks json default '{}' not null,

    constraint MandatePgP check ((isadminprotected = false and pgppubkey is null)  or (isadminprotected = true and pgppubkey is not null))
);

create table meta.Images (
  RowId serial primary key,
  Sha1Sum varchar(40),
  Image text not null,
  ImageId UUID not null default uuid_generate_v1mc(),
  ImageFormat varchar(64) not null,
  VanityUrl varchar(64) unique
);

create table meta.PromoCodes(
    RowId SERIAL PRIMARY KEY,
    TimeCreated Timestamp default utc(),
    Code varchar(16) not null,
    CommissionPercent decimal not null,
    UserRowId Integer references private.Users (RowId) not null,
    IsActive bool default true not null
);

create table bets.Match (
    RowId SERIAL PRIMARY KEY,
    MatchId UUID not null default uuid_generate_v1mc(),
    Title text not null,
    Description text not null,
    TimeCreated TIMESTAMP not null default UTC(),
    TimeToOpen TIMESTAMP default UTC(),
    IsComplete bool not null default false,
    Options varchar(64)[] not null,
    -- Base 64 images
    OptionsImages text[] not null,
    NumberOfOptions Integer not null,
    TimeToClose timestamp not null,
    CommissionPercent decimal not null,
    -- TODO: Add custom html content?
    IsActive bool default true not null,
    MetaData json default '{}' not null,
    CONSTRAINT CheckLength Check (
        array_length(Options, 1) = NumberOfOptions
    ),
    constraint CheckImagesLength Check(
        array_length(Options, 1) = NumberOfOptions
    ),
    Constraint IsOpen Check (TimeToClose > TimeToOpen)
);


create view bets.openMatches as (SELECT match.*, 
       (
         SELECT array_agg(coalesce(sum_gemsbet, 0))
         FROM (
           SELECT i, SUM(gemsbet) AS sum_gemsbet
           FROM generate_series(1, match.NumberOfOptions) AS i
           LEFT JOIN bets.pots 
             ON choiceIndex = i AND matchId = match.rowid
           GROUP BY i order by i
         ) AS sums
       ) AS gems
FROM bets.match where UTC() BETWEEN TimeToOpen and TimeToCLose  and isActive = true);

create view bets.matchData as (SELECT match.*, 
       (
         SELECT array_agg(coalesce(sum_gemsbet, 0))
         FROM (
           SELECT i, SUM(gemsbet) AS sum_gemsbet
           FROM generate_series(1, match.NumberOfOptions) AS i
           LEFT JOIN bets.pots 
             ON choiceIndex = i AND matchId = match.rowid
           GROUP BY i order by i
         ) AS sums
       ) AS gems
FROM bets.match;


create table bets.Pots(
    RowId SERIAL PRIMARY KEY,
    TimeCreated TIMESTAMP not null default UTC(),
    MatchId int references bets.Match (RowId) not null,
    UserRowId Integer references private.Users (RowId) not null,
    ChoiceIndex int not null,
    GemsBet Decimal not null,
    Anonymous bool default false not null,
    Pinned bool default false not null,
    PinnedLength int default 0 not null,
    CONSTRAINT PositiveGems Check (
        GemsBet >= 1
    ),
    CONSTRAINT PositiveChoiceIndex Check (
            ChoiceIndex >= 1
    )
);



create table bets.MatchResult(
    RowId SERIAL PRIMARY KEY,
    MatchId int references bets.Match (RowId) not null,
  --0 = Tie / No Contest, etc, else: the choiceindex
    Outcome Int not null,
    Time TIMESTAMP not null default UTC(),
    LargestBetter Integer references private.Users (RowId) not null,
    TotalGemsBet decimal not null,
    TotalBetters decimal not null,
    AveragePerBetter decimal not null,
    TotalGemsBetByCatagory decimal[] not null
);

create table bets.DepositPreBet(
    --  This is a mirror table for bets.pots
    --  It is seperate because it is critical that pre-bets do not get wrapped into
    --  bets.pots
    RowId SERIAL PRIMARY KEY,
    TimeCreated TIMESTAMP not null default UTC(),
    MatchId int references bets.Match(Rowid) not null,
    UserRowId Integer references private.Users (RowId) not null,
    ChoiceIndex int not null,
    GemsBet Decimal not null,
    BetId int references bets.Pots (RowId),
    constraint positivegems check (
            gemsbet >= 1
    ),
    CONSTRAINT PositiveChoiceIndex Check (
            ChoiceIndex >= 1
     )
)

create table private.AdminLoginCode(
     RowId serial primary key,
     Code varchar(64) not null,
     TimeIssued timestamp not null default UTC(),
     --10 minutes
     ExpireTimeSeconds decimal not null default 600,
     IsUsed bool default false not null
);

create table private.UserLoginEvent (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    LoginTime timestamp not null default UTC(),
    IpAddress inet not null,
    RequestHeader Json not null,
    LoginTokenRowId integer references private.AdminLoginCode (RowId)
);

create table private.userdepositevent (
   --TODO: ADD IS ACTIVE
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    TimeStarted timestamp not null default UTC(),
    ReceivingAddress varchar(256) not null,
    CoinType Varchar(12) not null,
    PriceUsdATOTS decimal not null,
    ValueATOTS decimal,
    DepositAmount decimal not null,
    ResultGems decimal not null,
    Finished bool not null default false,
    Expired bool not null default false,
    TimeEnded timestamp null,
    --TODO: Get the transaction ids and put them here
    PreBetId int references DepositPreBet(rowid)
);



create table private.WithdrawalTargets (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    Type varchar(32) not null,
    TimeAdded timestamp not null default UTC(),
    CreditCardBlob BYTEA,
    CreditCardBlobIv BYTEA,
    CryptoAddress varchar(256),
    Name varchar(64) not null,
    IsActive bool default true,
    constraint duplicateaddressprevention unique (cryptoaddress, userrowid),
    CONSTRAINT DuplicateNamePrevention UNIQUE (Name, UserRowId)
);

create table private.UserWithdrawalEvent (
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    WithdrawalTarget int references private.WithdrawalTargets (RowId) not null,
    Time timestamp not null default UTC(),
    IsComplete bool not null default false,
    IsActive bool not null default true,
    TotalGems decimal not null,
    GroupingStrategy varchar(16) not null,
    ConfTarget Decimal default 6,
    PriceUsdATOTS decimal not null,
    TimeCompleted timestamp null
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



create table meta.ConfigTable (
    GemToBtc decimal not null default 0.00000571
);

create table meta.Login (
    -- 604800 seconds = 2 weeks
    ValidLengthSeconds decimal not null default 604800
    -- 10 minutes
    ValidLengthSecondsAdmin decimal not null default 600
);

insert into meta.ConfigTable DEFAULT VALUES;

insert into meta.Login DEFAULT VALUES;

create table private.TokenIssued(
    RowId SERIAL PRIMARY KEY,
    UserRowId Integer references private.Users (RowId) not null,
    Token text not null,
    TimeIssued TIMESTAMP not null default UTC(),
    Duration Decimal not null,
    TimeExpires TIMESTAMP not null,
    JsonObject json not null,
    IsRevoked bool not null default false,
    TimeRevoked TIMESTAMP
);

create table private.FailedLoginAttempt(
    RowId SERIAL PRIMARY KEY,
    IpAddress inet not null,
    Headers json not null,
    Time TIMESTAMP not null default UTC(),
    UserName varchar(128) not null,
    Password BYTEA not null,
    SaltIv BYTEA not null,
    Email  varchar(128) not null
);

create table private.TransactionData (
    RowId SERIAL PRIMARY KEY,
    Time TIMESTAMP not null default UTC(),
    Fee decimal not null,
    OutputTotal decimal,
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
    Time timestamp not null default UTC(),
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
        (CoinValue - TRUNC(Fee / NumberOfOutputs, 8)) AS RecievedAfterFees,
        TotalGems,
        ValueUsd,
        ValueUsdAtGeneration,
        Fee,
        FeeValueUsd,
        (ot.PriceUsdATOTS) As PriceUsdCurrent,
        (we.PriceUsdATOTS) as PriceUsdOld,
        NumberOfOutputs,
        TRUNC(Fee / NumberOfOutputs, 8) AS FeePerPerson,
        cryptoAddress
    FROM
        private.outgoingtransaction as ot
        JOIN private.userwithdrawalevent AS we ON withdrawaleventid = we.rowid
        JOIN private.withdrawaltargets AS wt ON wt.rowid = we.withdrawaltarget
        JOIN private.transactiondata AS td ON td.rowid = transactionid
        JOIN private.Users AS users ON users.rowId = we.userRowId
);
create table private.UserGemBalanceChange (
    RowId SERIAL PRIMARY KEY,
    Time TIMESTAMP not null default UTC(),
    UserRowId Integer references private.Users (RowId) not null,
    Gems decimal not null,

    depositRowId Integer references private.UserDepositEvent (RowId),
    WithdrawalRowId Integer references private.UserWithdrawalEvent (RowId),
    PotRowId Integer references bets.Pots (RowId),
    ReferalPotRowId Integer references bets.Pots (RowId),
    MatchWinningRowId Integer references bets.MatchResult (RowId),
    MiscCause text,

    Taxed bool not null default false,
    --- E.g 97 for 100 at 3%
    GemsSpentInternally decimal,
    -- E.g 3, 3% commission
    GemsTaxed decimal,
    CONSTRAINT CheckTaxFields Check (
        (Taxed = false and GemsSpentInternally is NULL and GemsTaxed is NULL ) or
        (Taxed = true and GemsSpentInternally is not NULL and GemsTaxed is not NULL)
    )
);


create table private.HouseProfits (
    RowId SERIAL PRIMARY KEY,
    Gems decimal not null,
    BalanceChangeId Integer references private.UserGemBalanceChange (RowId),
    Time TIMESTAMP not null default UTC(),
    Reason text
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

create table private.IdVerificationPictures(
    RowId serial primary key,
    UserRowId Integer references private.Users (RowId) not null,
    Time timestamp default UTC(),
    -- in url base64 strings
    FirstPhoto text not null,
    SecondPhoto text not null,
    IsPending bool default true
);

create table private.IdVerificationJudgements(
    RowId serial primary key,
    VerifyId Integer references private.IdVerificationPictures (RowId) not null,
    Time timestamp default UTC(),
    IsValid bool not null
);

CREATE OR REPLACE FUNCTION AllocateBet
(TargetUserRowId int,
MatchRowId int,
TargetChoiceIndex int,
GemsChange decimal,
Anonymous bool)
RETURNS integer AS
$$
DECLARE
    UserGems integer;
    OccupiedChoiceIndex int;
    CommissionPercentage decimal;
    houseGems decimal;
    submissionGems decimal;
    PotRowId int;
    BalanceChangeId int;
    UserPromoCode varchar(16);
    Promo RECORD;
    PromoGems decimal;
BEGIN
    select Gems INTO UserGems from private.UserData where rowId = TargetUserRowId;
    select PromoCode INTO UserPromoCode from private.UserData where rowId = TargetUserRowId;

    IF UserGems IS NULL THEN
        RAISE NOTICE 'No user found with TargetUserRowId %', TargetUserRowId;
        return -1;
    END IF;

    IF GemsChange > UserGems THEN
         RAISE NOTICE 'Insufficient Funds %', GemsChange;
         return -2;
     END IF;

    select ChoiceIndex into OccupiedChoiceIndex from bets.Pots where MatchId = MatchRowId and UserRowId = TargetUserRowId;

    IF OccupiedChoiceIndex != TargetChoiceIndex and OccupiedChoiceIndex is not null THEN
        RAISE NOTICE 'Wrong Choice %, UserId = %', GemsChange, TargetUserRowId;
        return -3;
    END IF;

    SELECT ( commissionpercent / 100)
    INTO   commissionpercentage
    FROM   bets.OpenMatches
    WHERE  rowid = matchrowid
            AND iscomplete = false;

    IF commissionpercentage is NULL THEN
        RAISE NOTICE 'MatchInvalid %', GemsChange;
        return -4;
    END IF;

    houseGems := CEIL(commissionpercentage*GemsChange);
    submissionGems := GemsChange-houseGems;

    IF UserPromoCode IS NOT NULL THEN

        raise notice 'PROMOCODE NOT NULL: %', UserPromoCode;
        select * into Promo from meta.PromoCodes where PromoCodes.Code = UserPromoCode;

        --TOOD: NULLCHHECK THIS!!!!!
        --
        PromoGems := (Promo.CommissionPercent/100)*houseGems;
        houseGems :=  houseGems-PromoGems;
    END IF;

    raise notice 'houseGems: %', houseGems;
    raise notice 'submissionGems: %', submissionGems;

    raise notice 'promoGems: %', PromoGems;

    INSERT INTO bets.pots
                (matchid,
                userrowid,
                choiceindex,
                gemsbet,
                anonymous)
    VALUES     (matchrowid,
                targetuserrowid,
                targetchoiceindex,
                submissiongems,
                anonymous)
    returning rowid INTO potrowid;

    INSERT INTO private.usergembalancechange
                (userrowid,
                 gems,
                 potrowid,
                 Taxed,
                 GemsSpentInternally,
                 Gemstaxed
                 )

    VALUES     (TargetUserRowId,
                gemschange*-1,
                potrowid,
                true,
                submissiongems,
                houseGems
                )
                returning rowId into BalanceChangeId;


    IF UserPromoCode IS NOT NULL THEN
        INSERT INTO private.usergembalancechange
                        (userrowid,
                        gems,
                        ReferalPotRowId,
                        Taxed,
                        MiscCause
                        )

            VALUES     (Promo.UserRowid,
                        PromoGems,
                        potrowid,
                        false,
                      UserPromoCode
                        )
                        returning rowId into BalanceChangeId;

    END IF;
    insert into private.HouseProfits(Gems, BalanceChangeId) Values(houseGems, BalanceChangeId);
    return potrowid;
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'SQLERRM = %, SQLSTATE = %',
        SQLERRM, SQLSTATE;
        return -5;
END;
$$ LANGUAGE plpgsql;


CREATE OR REPLACE FUNCTION PreventMultiSideBetting()
RETURNS TRIGGER AS $$
BEGIN
    -- Check if the bet already exists in the table
    IF EXISTS (select ChoiceIndex from bets.Pots where MatcHid = new.MatchId and new.UserRowid = UserRowId
                and ChoiceIndex != new.ChoiceIndex
        ) THEN
        RAISE EXCEPTION 'You cannot bet on both sides, %', NEW.choiceindex;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER PreventMultiSideBettingTrigger
BEFORE INSERT ON bets.Pots
FOR EACH ROW EXECUTE FUNCTION PreventMultiSideBetting();

create table scraping.HltvScraping(
    RowId SERIAL PRIMARY KEY,
    Time timestamp not null default UTC(),
    Result json default '{}' not null
);

create table scraping.HltvMatches( 
    RowId SERIAL PRIMARY KEY,
    Time timestamp not null default UTC(),
    MatchId int references bets.Match (RowId) not null unique,
    HltvMatchId int not null,
    CompletionNotified boolean default false  not null
);
create table scraping.LOLETeamLookup(
    RowId SERIAL PRIMARY KEY,
    Time timestamp not null default UTC(),
    --  League players are too toxic to write full words 
    TeamNameShort varchar(64) unique not null,
    TeamNameLong varchar(256) unique not null,
    --game-tournaments.com link
    GTLink text not null
    --TODO: maybe add team info and stuff. Maybe not
);

create table scraping.LOlEMatches(
    RowId SERIAL PRIMARY KEY,
    Time timestamp not null default UTC(),
    MatchId int references bets.Match (RowId) not null unique,
    --Custom: The Short names are summed followed by the UNIX TimeStamp. 
    LoleMatchId text unique not null ,
    CompletionNotified boolean default false  not null,
    GTMatchLink text not null
);


create table Meta.Inquiry(

    RowId SERIAL PRIMARY KEY,
    Time Timestamp default UTC() not null,
    UserRowId Integer references private.Users (RowId),
    Viewed boolean default false not null,
    ViewTime timestamp,
    Complete boolean default false not null,
    CompleteTime timestamp,
    ParentId Integer references Meta.Inquiry (RowId),
    Category varchar(64) not null,
    Subject varcha(64) not null,
    Body Text not null,
);
-- select ChoiceId from bets.Match where MatchId = ? and UserId = ? LIMIT 1;
--create table bets.PotRegistry(
--    RowId SERIAL PRIMARY KEY,
 --   UserRowId Integer references private.Users (RowId) not null,
  --  MatchId int references bets.Match (RowId) not null,
   -- ChoiceIndex int
--)
--SELECT AllocateBet(RowId, 1, PRIVATE.RAND(2), PRIVATE.Rand(Floor(gems / 100)))
--FROM   PRIVATE.userdata
--WHERE  gems != 0;
SELECT 
    match.matchid, pots.matchid, ChoiceIndex, outcome, isComplete, sum(gemsbet),
     CASE 
        WHEN isComplete THEN 
        case 
          when outcome is null then 'ERROR'
          when outcome = ChoiceIndex then 'WIN'
          when outcome = 0 then 'REFUND'
          ELSE 'LOST'
        end
        ELSE 'PENDING'
    END AS output_string 
  from bets.pots 
left join bets.match on pots.matchid = match.rowid 
left join bets.matchResult on pots.matchid = matchResult.matchid
where userRowId = 1055 group by pots.matchid, ChoiceIndex, outcome, isComplete, match.matchid;

BEGIN;
 insert into private.UserGemBalanceChange(UserRowId, Gems, MatchWinningRowId, MiscCause) 
VALUES (select UserRowId, sum(GemsBet), ?, 'Refund' from bets.pots where pots.matchId = ? group by UserRowId)

ROLLBACK;
