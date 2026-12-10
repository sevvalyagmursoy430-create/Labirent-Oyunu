import 'dart:io';
import 'dart:typed_data';

const List<int> _sampleRates = [
  96000,
  88200,
  64000,
  48000,
  44100,
  32000,
  24000,
  22050,
  16000,
  12000,
  11025,
  8000,
  7350,
];

void main() {
  const targets = <String, String>{
    'assets/sesler/pembe_dunya_ses.aac': 'assets/sesler/pembe_dunya_ses.m4a',
    'assets/sesler/mavi_dunya_ses.aac': 'assets/sesler/mavi_dunya_ses.m4a',
    'assets/sesler/yesil_dunya_ses.aac': 'assets/sesler/yesil_dunya_ses.m4a',
  };

  for (final entry in targets.entries) {
    final srcFile = File(entry.key);
    if (!srcFile.existsSync()) {
      stderr.writeln('Kaynak dosya bulunamadı: ${entry.key}');
      exitCode = 1;
      continue;
    }

    final adtsBytes = srcFile.readAsBytesSync();
    final parsed = _parseAdts(adtsBytes);
    final m4aBytes = _buildM4a(parsed);
    final dstFile = File(entry.value);
    dstFile.writeAsBytesSync(m4aBytes);

    final durationSec = (parsed.frames.length * 1024) / parsed.sampleRate;
    stdout.writeln(
      'Remuxed ${entry.key} -> ${entry.value} '
      '(${parsed.frames.length} frames, ${parsed.sampleRate} Hz, '
      '${parsed.channelConfig}ch, ${durationSec.toStringAsFixed(1)}s, '
      '${m4aBytes.length} bytes)',
    );
  }
}

class _ParsedAdts {
  const _ParsedAdts({
    required this.audioObjectType,
    required this.sampleRateIndex,
    required this.sampleRate,
    required this.channelConfig,
    required this.frames,
    required this.totalPayloadBytes,
    required this.maxFrameBytes,
  });

  final int audioObjectType;
  final int sampleRateIndex;
  final int sampleRate;
  final int channelConfig;
  final List<Uint8List> frames;
  final int totalPayloadBytes;
  final int maxFrameBytes;
}

_ParsedAdts _parseAdts(Uint8List data) {
  final frames = <Uint8List>[];
  int? audioObjectType;
  int? sampleRateIndex;
  int? channelConfig;
  int totalPayloadBytes = 0;
  int maxFrameBytes = 0;

  int offset = 0;
  while (offset + 7 <= data.length) {
    // ADTS syncword 0xFFF arama
    if (data[offset] != 0xFF || (data[offset + 1] & 0xF0) != 0xF0) {
      offset++;
      continue;
    }

    final protectionAbsent = data[offset + 1] & 0x01;
    final headerLen = protectionAbsent == 1 ? 7 : 9;
    final profileMinusOne = (data[offset + 2] & 0xC0) >> 6;
    final srIdx = (data[offset + 2] & 0x3C) >> 2;
    final chCfg =
        ((data[offset + 2] & 0x01) << 2) | ((data[offset + 3] & 0xC0) >> 6);
    final frameLen =
        ((data[offset + 3] & 0x03) << 11) |
        (data[offset + 4] << 3) |
        ((data[offset + 5] & 0xE0) >> 5);

    if (frameLen <= headerLen || offset + frameLen > data.length) {
      break;
    }

    audioObjectType ??= profileMinusOne + 1;
    sampleRateIndex ??= srIdx;
    channelConfig ??= chCfg;

    final payload = Uint8List.sublistView(
      data,
      offset + headerLen,
      offset + frameLen,
    );
    frames.add(payload);
    totalPayloadBytes += payload.length;
    if (payload.length > maxFrameBytes) {
      maxFrameBytes = payload.length;
    }

    offset += frameLen;
  }

  if (frames.isEmpty ||
      audioObjectType == null ||
      sampleRateIndex == null ||
      channelConfig == null) {
    throw StateError('Geçerli ADTS AAC karesi bulunamadı.');
  }

  final sampleRate = _sampleRates[sampleRateIndex];
  return _ParsedAdts(
    audioObjectType: audioObjectType,
    sampleRateIndex: sampleRateIndex,
    sampleRate: sampleRate,
    channelConfig: channelConfig,
    frames: frames,
    totalPayloadBytes: totalPayloadBytes,
    maxFrameBytes: maxFrameBytes,
  );
}

Uint8List _buildM4a(_ParsedAdts adts) {
  final ftyp = _buildFtyp();
  // 1. geçiş: moov boyutunu ölçmek için geçici 0 offset ile oluştur
  final dummyMoov = _buildMoov(adts, chunkOffset: 0);
  final mdatDataOffset = ftyp.length + dummyMoov.length + 8;
  // 2. geçiş: gerçek mdat veri başlangıç ofseti ile moov oluştur
  final moov = _buildMoov(adts, chunkOffset: mdatDataOffset);

  final mdatSize = 8 + adts.totalPayloadBytes;
  final out = BytesBuilder(copy: false)
    ..add(ftyp)
    ..add(moov)
    ..add(_u32(mdatSize))
    ..add(_ascii('mdat'));

  for (final frame in adts.frames) {
    out.add(frame);
  }

  return out.takeBytes();
}

Uint8List _buildFtyp() {
  final body = BytesBuilder()
    ..add(_ascii('M4A '))
    ..add(_u32(0))
    ..add(_ascii('M4A '))
    ..add(_ascii('mp42'))
    ..add(_ascii('isom'));
  return _box('ftyp', body.takeBytes());
}

Uint8List _buildMoov(_ParsedAdts adts, {required int chunkOffset}) {
  final durationSamples = adts.frames.length * 1024;
  final mvhd = _buildMvhd(
    timescale: adts.sampleRate,
    duration: durationSamples,
  );
  final trak = _buildTrak(
    adts,
    durationSamples: durationSamples,
    chunkOffset: chunkOffset,
  );
  final body = BytesBuilder()
    ..add(mvhd)
    ..add(trak);
  return _box('moov', body.takeBytes());
}

Uint8List _buildMvhd({required int timescale, required int duration}) {
  final b = BytesBuilder()
    ..add(_u32(0)) // creation_time
    ..add(_u32(0)) // modification_time
    ..add(_u32(timescale))
    ..add(_u32(duration))
    ..add(_u32(0x00010000)) // rate 1.0
    ..add(_u16(0x0100)) // volume 1.0
    ..add(Uint8List(10)) // reserved
    ..add(_identityMatrix())
    ..add(Uint8List(24)) // pre_defined
    ..add(_u32(2)); // next_track_ID
  return _fullBox('mvhd', 0, 0, b.takeBytes());
}

Uint8List _buildTrak(
  _ParsedAdts adts, {
  required int durationSamples,
  required int chunkOffset,
}) {
  final tkhd = _buildTkhd(duration: durationSamples);
  final mdia = _buildMdia(
    adts,
    durationSamples: durationSamples,
    chunkOffset: chunkOffset,
  );
  final body = BytesBuilder()
    ..add(tkhd)
    ..add(mdia);
  return _box('trak', body.takeBytes());
}

Uint8List _buildTkhd({required int duration}) {
  final b = BytesBuilder()
    ..add(_u32(0)) // creation_time
    ..add(_u32(0)) // modification_time
    ..add(_u32(1)) // track_ID
    ..add(_u32(0)) // reserved
    ..add(_u32(duration))
    ..add(Uint8List(8)) // reserved
    ..add(_u16(0)) // layer
    ..add(_u16(0)) // alternate_group
    ..add(_u16(0x0100)) // volume 1.0 (audio track)
    ..add(_u16(0)) // reserved
    ..add(_identityMatrix())
    ..add(_u32(0)) // width
    ..add(_u32(0)); // height
  return _fullBox('tkhd', 0, 0x000003, b.takeBytes());
}

Uint8List _buildMdia(
  _ParsedAdts adts, {
  required int durationSamples,
  required int chunkOffset,
}) {
  final mdhd = BytesBuilder()
    ..add(_u32(0)) // creation_time
    ..add(_u32(0)) // modification_time
    ..add(_u32(adts.sampleRate))
    ..add(_u32(durationSamples))
    ..add(_u16(0x55C4)) // language 'und'
    ..add(_u16(0));

  final hdlr = BytesBuilder()
    ..add(_u32(0)) // pre_defined
    ..add(_ascii('soun'))
    ..add(Uint8List(12)) // reserved
    ..add(_ascii('SoundHandler'))
    ..addByte(0);

  final minf = _buildMinf(adts, chunkOffset: chunkOffset);

  final body = BytesBuilder()
    ..add(_fullBox('mdhd', 0, 0, mdhd.takeBytes()))
    ..add(_fullBox('hdlr', 0, 0, hdlr.takeBytes()))
    ..add(minf);
  return _box('mdia', body.takeBytes());
}

Uint8List _buildMinf(_ParsedAdts adts, {required int chunkOffset}) {
  final smhd = _fullBox('smhd', 0, 0, Uint8List(4));
  final urlBox = _fullBox('url ', 0, 0x000001, Uint8List(0));
  final drefBody = BytesBuilder()
    ..add(_u32(1))
    ..add(urlBox);
  final dinf = _box('dinf', _fullBox('dref', 0, 0, drefBody.takeBytes()));
  final stbl = _buildStbl(adts, chunkOffset: chunkOffset);

  final body = BytesBuilder()
    ..add(smhd)
    ..add(dinf)
    ..add(stbl);
  return _box('minf', body.takeBytes());
}

Uint8List _buildStbl(_ParsedAdts adts, {required int chunkOffset}) {
  final frameCount = adts.frames.length;

  // stsd -> mp4a -> esds
  final esds = _buildEsds(adts);
  final mp4aBody = BytesBuilder()
    ..add(Uint8List(6)) // reserved
    ..add(_u16(1)) // data_reference_index
    ..add(Uint8List(8)) // reserved
    ..add(_u16(adts.channelConfig))
    ..add(_u16(16)) // sample size
    ..add(_u16(0)) // pre_defined
    ..add(_u16(0)) // reserved
    ..add(_u32(adts.sampleRate << 16))
    ..add(esds);
  final mp4a = _box('mp4a', mp4aBody.takeBytes());

  final stsdBody = BytesBuilder()
    ..add(_u32(1))
    ..add(mp4a);
  final stsd = _fullBox('stsd', 0, 0, stsdBody.takeBytes());

  // stts: tüm kareler 1024 örnek uzunluğunda
  final sttsBody = BytesBuilder()
    ..add(_u32(1))
    ..add(_u32(frameCount))
    ..add(_u32(1024));
  final stts = _fullBox('stts', 0, 0, sttsBody.takeBytes());

  // stsc: tüm kareler tek bitişik chunk içinde
  final stscBody = BytesBuilder()
    ..add(_u32(1))
    ..add(_u32(1)) // first_chunk
    ..add(_u32(frameCount)) // samples_per_chunk
    ..add(_u32(1)); // sample_description_index
  final stsc = _fullBox('stsc', 0, 0, stscBody.takeBytes());

  // stsz: her karenin bayt boyutu
  final stszBody = BytesBuilder()
    ..add(_u32(0)) // variable sample size
    ..add(_u32(frameCount));
  for (final f in adts.frames) {
    stszBody.add(_u32(f.length));
  }
  final stsz = _fullBox('stsz', 0, 0, stszBody.takeBytes());

  // stco: mdat içindeki chunk başlangıç ofseti
  final stcoBody = BytesBuilder()
    ..add(_u32(1))
    ..add(_u32(chunkOffset));
  final stco = _fullBox('stco', 0, 0, stcoBody.takeBytes());

  final body = BytesBuilder()
    ..add(stsd)
    ..add(stts)
    ..add(stsc)
    ..add(stsz)
    ..add(stco);
  return _box('stbl', body.takeBytes());
}

Uint8List _buildEsds(_ParsedAdts adts) {
  final asc0 = ((adts.audioObjectType & 0x1F) << 3) |
      ((adts.sampleRateIndex & 0x0E) >> 1);
  final asc1 = ((adts.sampleRateIndex & 0x01) << 7) |
      ((adts.channelConfig & 0x0F) << 3);

  final durationSec = (adts.frames.length * 1024) / adts.sampleRate;
  final avgBitrate = durationSec > 0
      ? ((adts.totalPayloadBytes * 8) / durationSec).round()
      : 128000;
  final maxBitrate = ((adts.maxFrameBytes * 8 * adts.sampleRate) / 1024)
      .round()
      .clamp(avgBitrate, 512000);

  // DecoderSpecificInfo (tag 0x05)
  final decSpecific = Uint8List.fromList([0x05, 0x02, asc0, asc1]);

  // DecoderConfigDescriptor (tag 0x04)
  final decConfigPayload = BytesBuilder()
    ..addByte(0x40) // MPEG-4 Audio
    ..addByte(0x15) // AudioStream (0x05 << 2 | 1)
    ..addByte((adts.maxFrameBytes >> 16) & 0xFF)
    ..addByte((adts.maxFrameBytes >> 8) & 0xFF)
    ..addByte(adts.maxFrameBytes & 0xFF)
    ..add(_u32(maxBitrate))
    ..add(_u32(avgBitrate))
    ..add(decSpecific);
  final decConfigBytes = decConfigPayload.takeBytes();
  final decConfig = BytesBuilder()
    ..addByte(0x04)
    ..addByte(decConfigBytes.length)
    ..add(decConfigBytes);

  // SLConfigDescriptor (tag 0x06)
  final slConfig = Uint8List.fromList([0x06, 0x01, 0x02]);

  // ES_Descriptor (tag 0x03)
  final esPayload = BytesBuilder()
    ..add(_u16(1)) // ES_ID
    ..addByte(0x00) // flags
    ..add(decConfig.takeBytes())
    ..add(slConfig);
  final esPayloadBytes = esPayload.takeBytes();

  final esdsBody = BytesBuilder()
    ..addByte(0x03)
    ..addByte(esPayloadBytes.length)
    ..add(esPayloadBytes);

  return _fullBox('esds', 0, 0, esdsBody.takeBytes());
}

Uint8List _identityMatrix() {
  final b = BytesBuilder()
    ..add(_u32(0x00010000))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0x00010000))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0))
    ..add(_u32(0x40000000));
  return b.takeBytes();
}

Uint8List _box(String type, Uint8List payload) {
  final b = BytesBuilder(copy: false)
    ..add(_u32(8 + payload.length))
    ..add(_ascii(type))
    ..add(payload);
  return b.takeBytes();
}

Uint8List _fullBox(String type, int version, int flags, Uint8List payload) {
  final vf = ((version & 0xFF) << 24) | (flags & 0xFFFFFF);
  final b = BytesBuilder(copy: false)
    ..add(_u32(12 + payload.length))
    ..add(_ascii(type))
    ..add(_u32(vf))
    ..add(payload);
  return b.takeBytes();
}

Uint8List _u32(int value) {
  final bd = ByteData(4)..setUint32(0, value, Endian.big);
  return bd.buffer.asUint8List();
}

Uint8List _u16(int value) {
  final bd = ByteData(2)..setUint16(0, value, Endian.big);
  return bd.buffer.asUint8List();
}

Uint8List _ascii(String text) => Uint8List.fromList(text.codeUnits);
