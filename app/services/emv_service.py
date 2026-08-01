def parse_tlv(data: str):
    result = []
    i = 0

    while i < len(data):

        # -------- TAG --------
        tag = data[i:i+2]
        i += 2

        # Multi-byte tag
        if (int(tag, 16) & 0x1F) == 0x1F:
            while True:
                b = data[i:i+2]
                tag += b
                i += 2

                # Last tag byte
                if (int(b, 16) & 0x80) == 0:
                    break

        # -------- LENGTH --------
        first_len = int(data[i:i+2], 16)
        i += 2

        if first_len & 0x80:
            num_bytes = first_len & 0x7F
            length = int(data[i:i+num_bytes*2], 16)
            i += num_bytes * 2
        else:
            length = first_len

        # -------- VALUE --------
        value = data[i:i+length*2]
        i += length*2

        result.append({
            "tag": tag,
            "length": length,
            "value": value
        })

    return result