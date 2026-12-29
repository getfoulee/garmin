/*
 * Loaded in the simulator (LD_PRELOAD), where nobody is there to click.
 *
 * The app sends a message to the phone when it starts. Without a phone, the
 * simulator opens « There is no data connection » and waits for ever, most of
 * the time before the first test. This answers that dialog, and that one only:
 * any other is written to the log and left open, so the run fails and says why.
 */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdio.h>
#include <string.h>

#define EXPECTED "There is no data connection"
#define GTK_RESPONSE_OK (-5)

int gtk_dialog_run(void *dialog)
{
    void (*get)(void *, const char *, ...) = dlsym(RTLD_DEFAULT, "g_object_get");
    int (*run)(void *) = dlsym(RTLD_NEXT, "gtk_dialog_run");
    char *text = NULL;

    get(dialog, "text", &text, NULL);
    if (text != NULL && strncmp(text, EXPECTED, strlen(EXPECTED)) == 0)
        return GTK_RESPONSE_OK;

    fprintf(stderr, "Unexpected dialog: %s\n", text != NULL ? text : "(no text)");
    return run(dialog);
}
