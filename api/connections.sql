--This is used in managing open connections for evelisteners
create table OpenConnection (
    ConnectionTime default current_timestamp not null,
    Path text not null,
    IpAddress text not null,
    userId int,
    Query JSON,
    token text
);

