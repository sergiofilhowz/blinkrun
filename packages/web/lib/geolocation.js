// What `navigator.geolocation` answers with. Who is asked and when is in geolocation.kova.
const { expose, refuse } = library("shape.js");

const parts = new WeakMap();

class GeolocationCoordinates {
  constructor() { refuse(new.target); }
  get latitude() { return parts.get(this).latitude; }
  get longitude() { return parts.get(this).longitude; }
  get altitude() { return parts.get(this), null; }
  get accuracy() { return parts.get(this).accuracy; }
  get altitudeAccuracy() { return parts.get(this), null; }
  get heading() { return parts.get(this), null; }
  get speed() { return parts.get(this), null; }
  toJSON() {
    const { accuracy, latitude, longitude, altitude, altitudeAccuracy, heading, speed } = this;
    return { accuracy, latitude, longitude, altitude, altitudeAccuracy, heading, speed };
  }
}

class GeolocationPosition {
  constructor() { refuse(new.target); }
  get coords() { return parts.get(this).coords; }
  get timestamp() { return parts.get(this).timestamp; }
  toJSON() { return { timestamp: this.timestamp, coords: this.coords }; }
}

class GeolocationPositionError {
  constructor() { refuse(new.target); }
  get code() { return parts.get(this).code; }
  get message() { return parts.get(this).message; }
}
["PERMISSION_DENIED", "POSITION_UNAVAILABLE", "TIMEOUT"].forEach((name, i) => {
  for (const holder of [GeolocationPositionError, GeolocationPositionError.prototype]) {
    Object.defineProperty(holder, name, { value: i + 1, enumerable: true });
  }
});

function make(Class, of) {
  const made = Object.create(Class.prototype);
  parts.set(made, of);
  return made;
}

const positionOf = (latitude, longitude, accuracy, timestamp) =>
  make(GeolocationPosition, { timestamp, coords: make(GeolocationCoordinates, { latitude, longitude, accuracy }) });
const errorOf = (code, message) => make(GeolocationPositionError, { code, message });

expose(GeolocationCoordinates, GeolocationPosition, GeolocationPositionError);
return { GeolocationCoordinates, GeolocationPosition, GeolocationPositionError, positionOf, errorOf };
