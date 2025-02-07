create table CacheControl (
    Endpoint string not null,
    Token string,
    Ip string,
    LastProvided int not null
);

create index Cache_Token_Idx on CacheControl (Token);

create index Cache_Ip_Idx on CacheControl (Ip);

--*/
--
