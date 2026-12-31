class PhishingRequest {
  final String url;

  const PhishingRequest({
    required this.url,
  });

  Map<String, dynamic> toJson() {
    return {
      'url': url,
    };
  }
}
