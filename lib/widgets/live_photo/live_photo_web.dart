import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:html' as html;

Future<Uint8List> makeAndroidMotionPhoto(Uint8List videoBytes, String mimeType, double coverSeconds) async {
  if (videoBytes.length < 12 || ascii.decode(videoBytes.sublist(4, 8), allowInvalid: true) != 'ftyp') {
    throw Exception('Đầu vào hiện cần video MP4 hợp lệ để tạo Motion Photo Android.');
  }
  final objectUrl = html.Url.createObjectUrlFromBlob(html.Blob([videoBytes], mimeType));
  final video = html.VideoElement()..src = objectUrl..preload = 'auto'..muted = true;
  try {
    await video.onLoadedMetadata.first.timeout(const Duration(seconds: 25));
    final duration = video.duration.isFinite ? video.duration : 0.0;
    final seek = coverSeconds.clamp(0.0, duration > 0 ? duration : 0.0).toDouble();
    if (seek > 0) {
      video.currentTime = seek;
      await video.onSeeked.first.timeout(const Duration(seconds: 15));
    }
    if (video.videoWidth <= 0 || video.videoHeight <= 0) throw Exception('Không đọc được khung hình video.');
    final canvas = html.CanvasElement(width: video.videoWidth, height: video.videoHeight);
    canvas.context2D.drawImage(video, 0, 0);
    final dataUrl = canvas.toDataUrl('image/jpeg', .94);
    final jpeg = Uint8List.fromList(base64Decode(dataUrl.split(',').last));
    final xmp = utf8.encode('''<x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"><rdf:Description xmlns:Camera="http://ns.google.com/photos/1.0/camera/" xmlns:GContainer="http://ns.google.com/photos/1.0/container/" xmlns:GContainerItem="http://ns.google.com/photos/1.0/container/item/" Camera:MotionPhoto="1" Camera:MotionPhotoVersion="1" Camera:MotionPhotoPresentationTimestampUs="${(seek * 1000000).round()}" Camera:MicroVideo="1" Camera:MicroVideoVersion="1" Camera:MicroVideoOffset="${videoBytes.length}" Camera:MicroVideoPresentationTimestampUs="${(seek * 1000000).round()}"><GContainer:Directory><rdf:Seq><rdf:li rdf:parseType="Resource"><GContainer:Item GContainerItem:Mime="image/jpeg" GContainerItem:Semantic="Primary" GContainerItem:Length="0" GContainerItem:Padding="0"/></rdf:li><rdf:li rdf:parseType="Resource"><GContainer:Item GContainerItem:Mime="video/mp4" GContainerItem:Semantic="MotionPhoto" GContainerItem:Length="${videoBytes.length}" GContainerItem:Padding="0"/></rdf:li></rdf:Seq></GContainer:Directory></rdf:Description></rdf:RDF></x:xmpmeta>''');
    final packet = Uint8List.fromList([...ascii.encode('http://ns.adobe.com/xap/1.0/\u0000'), ...xmp]);
    final segmentLength = packet.length + 2;
    if (segmentLength > 65535) throw Exception('Metadata ảnh vượt giới hạn JPEG.');
    final marker = Uint8List.fromList([0xFF, 0xE1, (segmentLength >> 8) & 255, segmentLength & 255, ...packet]);
    var sos = -1;
    for (var i = 2; i + 1 < jpeg.length; i++) {
      if (jpeg[i] == 0xFF && jpeg[i + 1] == 0xDA) { sos = i; break; }
    }
    if (sos < 0) throw Exception('Ảnh bìa JPEG không hợp lệ.');
    return Uint8List.fromList([...jpeg.sublist(0, sos), ...marker, ...jpeg.sublist(sos), ...videoBytes]);
  } finally {
    html.Url.revokeObjectUrl(objectUrl);
    video.remove();
  }
}

void saveBrowserFile(Uint8List bytes, String fileName, String mimeType) {
  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url);
  anchor.download = fileName;
  anchor.style.display = 'none';
  html.document.body?.children.add(anchor);
  anchor.click();
  anchor.remove();
  Future<void>.delayed(const Duration(seconds: 2), () => html.Url.revokeObjectUrl(url));
}
