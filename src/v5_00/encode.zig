const mqtt = @import("../mqtt.zig");

const Property = mqtt.v5_00.Property;

fn property(
    comptime E: type,
    encoder: *mqtt.Encoder,
    payload: *const Property.Payload(E),
) void {
    const id: mqtt.uvar = .{ .val = @intFromEnum(payload.*) };
    encoder.writeUvar(id);

    switch (payload.*) {
        inline else => |p, tag| {
            const data = comptime block: {
                const prop: Property = @enumFromInt(@intFromEnum(tag));
                break :block prop.data();
            };

            switch (data) {
                .bool => encoder.writeU8(@intFromBool(p)),
                .qos, .payload_format => encoder.writeU8(@intFromEnum(p)),
                .u8 => encoder.writeU8(p),
                .u16, .non_zero_u16 => encoder.writeU16(p),
                .u32, .non_zero_u32 => encoder.writeU32(p),
                .uvar, .non_zero_uvar => encoder.writeUvar(p),
                .binary_data, .utf8_string => encoder.writeByteStr(p),
                .utf8_string_pair => {
                    encoder.writeByteStr(p.key);
                    encoder.writeByteStr(p.val);
                },
            }
        },
    }
}

const testing = @import("std").testing;

test "encode v5 PUBLISH property" {
    const Payload = Property.Payload(mqtt.v5_00.PublishProperty);

    var buf: [16]u8 = undefined;
    var encoder: mqtt.Encoder = undefined;
    var payload: Payload = undefined;

    encoder = .{ .buf = buf[0..] };
    payload = .{ .payload_format_indicator = .utf_8 };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x01, 0x01 }, buf[0..2]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .message_expiry_interval = 60 };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x02, 0x00, 0x00, 0x00, 0x3C }, buf[0..5]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .content_type = "type" };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x03, 0x00, 0x04, 0x74, 0x79, 0x70, 0x65 }, buf[0..7]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .response_topic = "a/b/c" };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x08, 0x00, 0x05, 0x61, 0x2F, 0x62, 0x2F, 0x63 }, buf[0..8]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .correlation_data = "data" };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x09, 0x00, 0x04, 0x64, 0x61, 0x74, 0x61 }, buf[0..7]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .subscription_identifier = .{ .val = 0xFF } };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x02, 0x00, 0x00, 0x00, 0x3C }, buf[0..5]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .topic_alias = 0x0A };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x02, 0x00, 0x00, 0x00, 0x3C }, buf[0..5]);

    @memset(&buf, undefined);
    encoder = .{ .buf = buf[0..] };
    payload = .{ .user_property = .{ .key = "key", .val = "val" } };
    mqtt.v5_00.encode.property(mqtt.v5_00.PublishProperty, &encoder, &payload);
    try testing.expectEqualSlices(u8, &.{ 0x02, 0x00, 0x00, 0x00, 0x3C }, buf[0..5]);
}
