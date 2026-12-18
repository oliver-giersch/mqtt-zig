const mqtt = @import("../mqtt.zig");

const Property = mqtt.v5_00.Property;

fn property(
    comptime E: type,
    encoder: *mqtt.Encoder,
    payload: *const Property.Payload(E),
) void {
    const id: mqtt.uvar = .{ .val = @backingInt(payload.*) };
    encoder.writeUvar(id);

    switch (payload.*) {
        inline else => |p, tag| {
            const data = comptime block: {
                const prop: Property = @fromBackingInt(@intCast(@backingInt(tag)));
                break :block prop.data();
            };

            switch (data) {
                .bool => encoder.writeU8(@intFromBool(p)),
                .qos, .payload_format => encoder.writeU8(@backingInt(p)),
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

    const cases = [_]struct { payload: Payload, expected: []const u8 }{
        .{
            .payload = .{ .payload_format_indicator = .utf_8 },
            .expected = &.{ 0x01, 0x01 },
        },
        .{
            .payload = .{ .message_expiry_interval = 60 },
            .expected = &.{ 0x02, 0x00, 0x00, 0x00, 0x3C },
        },
        .{
            .payload = .{ .content_type = "type" },
            .expected = "\x03\x00\x04type",
        },
        .{
            .payload = .{ .response_topic = "a/b/c" },
            .expected = "\x08\x00\x05a/b/c",
        },
        .{
            .payload = .{ .correlation_data = "data" },
            .expected = "\x09\x00\x04data",
        },
        .{
            .payload = .{ .subscription_identifier = .{ .val = 0xFF } },
            .expected = &.{ 0x0B, 0xFF, 0x01 },
        },
        .{
            .payload = .{ .topic_alias = 0x0A },
            .expected = &.{ 0x23, 0x00, 0x0A },
        },
        .{
            .payload = .{ .user_property = .{ .key = "key", .val = "val" } },
            .expected = "\x26\x00\x03key\x00\x03val",
        },
    };

    for (&cases) |*case| {
        var buf: [16]u8 = undefined;
        var encoder: mqtt.Encoder = .{ .buf = &buf };
        property(mqtt.v5_00.PublishProperty, &encoder, &case.payload);
        const written = buf.len - encoder.buf.len;
        try testing.expectEqualSlices(u8, case.expected, buf[0..written]);
    }
}
