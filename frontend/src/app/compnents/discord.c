#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <discord.h>
#include <stdlib.h>
#include <arpa/inet.h>
char* globalStr;
u64snowflake channel;
struct discord *client;
int successful = 0;
void* done(struct discord *client, struct discord_response *resp){
    printf("!1\n");
}

void* fail(struct discord *client, struct discord_response *resp){
    printf("!2\n");
}
void on_ready(struct discord *client, const struct discord_ready *event) {
    struct discord_create_message params = { .content = globalStr };
    struct discord_ret_message returnCallback = {.done = &done, .fail = &fail };
    discord_create_message(client, channel, &params, &returnCallback);
}


int main(int argc, char** argv) {
    printf("%d\n", argc);

    ccord_global_init();
    client = discord_init("REDACTED");

    channel = 1333082657738850399;
    assert(client != NULL);

    printf("!\n");
    int server_fd, client_fd;
    struct sockaddr_in server_addr, client_addr;
    socklen_t addr_len = sizeof(client_addr);
    char buffer[1024];

    server_fd = socket(AF_INET, SOCK_STREAM, 0);
    server_addr.sin_family = AF_INET;
    server_addr.sin_addr.s_addr = INADDR_ANY;
    server_addr.sin_port = htons(5100);
    bind(server_fd, (struct sockaddr*)&server_addr, sizeof(server_addr));
    listen(server_fd, 1);

    while (1) {
        printf("!\n");
        client_fd = accept(server_fd, (struct sockaddr*)&client_addr, &addr_len);
        printf("2\n");

        int len = read(client_fd, buffer, sizeof(buffer) - 1);
        uint64_t* channelFromBuffer = (uint64_t*)buffer;
        printf("%ld\n", *channelFromBuffer);
        if (len <= 0) continue;
        buffer[len] = '\0';
        char* payload = (char*)malloc(len-8);
        strcpy(payload, &buffer[8]);
        struct discord_create_message params = { .content = payload };
        struct discord_ret_message returnCallback = {.done = &done, .fail = &fail, .sync = DISCORD_SYNC_FLAG };
        discord_create_message(client, *channelFromBuffer, &params, &returnCallback);
        close(client_fd);
        free(payload);
    }

    close(server_fd);

    return 0;
}
