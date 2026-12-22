function handler(event) {
    var request = event.request;
    var lastPart = request.uri.split('/').pop();

    if (lastPart.indexOf('.') === -1) {
        request.uri = '/index.html';
    }

    return request;
}
