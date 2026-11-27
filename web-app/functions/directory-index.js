// CloudFront Functions (cloudfront-js-2.0) viewer-request handler for
// multi-page static sites served from a private S3 REST origin.
//
// S3 REST endpoints (unlike S3 website endpoints) do not resolve directory
// indexes, so:
//   /blog/        -> rewritten to /blog/index.html
//   /blog         -> 301 to /blog/ (query string kept), matching the usual
//                    static host behaviour so relative URLs resolve correctly
//   /rss.xml      -> unchanged (the last path segment has an extension)
function handler(event) {
  var request = event.request;
  var uri = request.uri;

  if (uri.endsWith('/')) {
    request.uri = uri + 'index.html';
    return request;
  }

  var lastSegment = uri.substring(uri.lastIndexOf('/') + 1);
  if (lastSegment.includes('.')) {
    return request;
  }

  // Values are passed through as received, without re-encoding.
  var params = [];
  var querystring = request.querystring;
  Object.keys(querystring).forEach(function (key) {
    var entry = querystring[key];
    var values = entry.multiValue ? entry.multiValue : [entry];
    values.forEach(function (item) {
      params.push(item.value === '' ? key : key + '=' + item.value);
    });
  });

  return {
    statusCode: 301,
    statusDescription: 'Moved Permanently',
    headers: {
      location: { value: uri + '/' + (params.length ? '?' + params.join('&') : '') },
      'cache-control': { value: 'public, max-age=3600' },
    },
  };
}
