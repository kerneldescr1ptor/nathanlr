//
//  xpc/xpc.h — project-local XPC prototypes
//
//  Theos for Windows ships a stripped iPhoneOS SDK which either lacks XPC
//  headers entirely or only carries a tiny subset. libxpc is resident on iOS,
//  so we only need declarations to compile and link. These are taken from the
//  open XNU/Apple XPC private headers.
//
//  This header is found before the SDK copy because
//  -Iusprebooter/External/include is passed on the command line.
//

#pragma once

#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>
#include <mach/mach.h>
#include <mach/message.h>
#include <dispatch/dispatch.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef const struct _xpc_type_s *xpc_type_t;
typedef void *xpc_object_t;
typedef xpc_object_t xpc_connection_t;
typedef xpc_object_t xpc_dictionary_t;
typedef xpc_object_t xpc_pipe_t;

typedef void (^xpc_handler_t)(xpc_object_t event);
typedef bool (^xpc_dictionary_applier_t)(const char *key, xpc_object_t value);
typedef bool (^xpc_array_applier_t)(size_t index, xpc_object_t value);

extern const struct _xpc_type_s _xpc_type_error;
extern const struct _xpc_type_s _xpc_type_dictionary;
extern const struct _xpc_type_s _xpc_type_array;
extern const struct _xpc_type_s _xpc_type_string;
extern const struct _xpc_type_s _xpc_type_data;
extern const struct _xpc_type_s _xpc_type_bool;
extern const struct _xpc_type_s _xpc_type_int64;
extern const struct _xpc_type_s _xpc_type_uint64;
extern const struct _xpc_type_s _xpc_type_double;
extern const struct _xpc_type_s _xpc_type_null;
extern const struct _xpc_type_s _xpc_type_connection;
extern const struct _xpc_type_s _xpc_type_endpoint;

#define XPC_TYPE_ERROR      (&_xpc_type_error)
#define XPC_TYPE_DICTIONARY (&_xpc_type_dictionary)
#define XPC_TYPE_ARRAY      (&_xpc_type_array)
#define XPC_TYPE_STRING     (&_xpc_type_string)
#define XPC_TYPE_DATA       (&_xpc_type_data)
#define XPC_TYPE_BOOL       (&_xpc_type_bool)
#define XPC_TYPE_INT64      (&_xpc_type_int64)
#define XPC_TYPE_UINT64     (&_xpc_type_uint64)
#define XPC_TYPE_DOUBLE     (&_xpc_type_double)
#define XPC_TYPE_NULL       (&_xpc_type_null)
#define XPC_TYPE_CONNECTION (&_xpc_type_connection)
#define XPC_TYPE_ENDPOINT   (&_xpc_type_endpoint)

#ifndef XPC_GIVES_REFERENCE
#define XPC_GIVES_REFERENCE
#endif

#define XPC_CONNECTION_MACH_SERVICE_PRIVILEGED (1 << 1)

xpc_type_t xpc_get_type(xpc_object_t object);
char *xpc_copy_description(xpc_object_t object);

void xpc_release(xpc_object_t object);
xpc_object_t xpc_retain(xpc_object_t object);
xpc_object_t xpc_null_create(void);

xpc_connection_t xpc_connection_create_mach_service(const char *name,
                                                    dispatch_queue_t targetq,
                                                    uint64_t flags);
xpc_connection_t xpc_connection_create(const char *name, dispatch_queue_t q);
void xpc_connection_set_event_handler(xpc_connection_t connection, xpc_handler_t handler);
void xpc_connection_activate(xpc_connection_t connection);
void xpc_connection_resume(xpc_connection_t connection);
void xpc_connection_suspend(xpc_connection_t connection);
void xpc_connection_cancel(xpc_connection_t connection);
void xpc_connection_send_message(xpc_connection_t connection, xpc_object_t message);
void xpc_connection_send_message_with_reply(xpc_connection_t connection,
                                            xpc_object_t message,
                                            dispatch_queue_t replyq,
                                            xpc_handler_t handler);
xpc_object_t xpc_connection_send_message_with_reply_sync(xpc_connection_t connection,
                                                         xpc_object_t message);

xpc_object_t xpc_dictionary_create(const char *const *keys,
                                   const xpc_object_t *values,
                                   size_t count);
xpc_object_t xpc_dictionary_create_empty(void);
xpc_object_t xpc_dictionary_create_reply(xpc_object_t original);
void xpc_dictionary_set_int64(xpc_object_t dictionary, const char *key, int64_t value);
void xpc_dictionary_set_uint64(xpc_object_t dictionary, const char *key, uint64_t value);
void xpc_dictionary_set_string(xpc_object_t dictionary, const char *key, const char *value);
void xpc_dictionary_set_data(xpc_object_t dictionary, const char *key,
                             const void *bytes, size_t length);
void xpc_dictionary_set_bool(xpc_object_t dictionary, const char *key, bool value);
void xpc_dictionary_set_mach_send(xpc_object_t dictionary, const char *key, mach_port_t port);
int64_t xpc_dictionary_get_int64(xpc_object_t dictionary, const char *key);
uint64_t xpc_dictionary_get_uint64(xpc_object_t dictionary, const char *key);
const char *xpc_dictionary_get_string(xpc_object_t dictionary, const char *key);
const void *xpc_dictionary_get_data(xpc_object_t dictionary, const char *key, size_t *length);
bool xpc_dictionary_get_bool(xpc_object_t dictionary, const char *key);
xpc_object_t xpc_dictionary_get_value(xpc_object_t dictionary, const char *key);
mach_port_t xpc_dictionary_copy_mach_send(xpc_object_t dictionary, const char *key);
void xpc_dictionary_get_audit_token(xpc_object_t dictionary, audit_token_t *token);

xpc_object_t xpc_array_create(const xpc_object_t *objects, size_t count);
void xpc_array_append_value(xpc_object_t array, xpc_object_t value);
size_t xpc_array_get_count(xpc_object_t array);
xpc_object_t xpc_array_get_value(xpc_object_t array, size_t index);

const char *xpc_string_get_string_ptr(xpc_object_t string);
const void *xpc_data_get_bytes_ptr(xpc_object_t data);
size_t xpc_data_get_length(xpc_object_t data);

// Private/libxpc pipe API used by the updatebrain / dtsecurity launcher.
xpc_pipe_t xpc_pipe_create_from_port(mach_port_t port, uint32_t flags);
int xpc_pipe_receive(mach_port_t port, xpc_object_t *message);
int xpc_pipe_routine_reply(xpc_object_t reply);

#ifdef __cplusplus
}
#endif
