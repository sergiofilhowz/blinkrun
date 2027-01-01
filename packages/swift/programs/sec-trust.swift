// Certificates and whether they are believed: chains, names, times, uses, sizes and hashes, each with what is said of it. All of them
// were made for this: a root of our own, and what it or another signed rightly or wrongly.
import Foundation
/// When all of this is looked at: not later, when some of them have had their time
let then = Date(timeIntervalSinceReferenceDate: 821_664_000) as CFDate
let pems: [String: String] = [
    "ca": "MIIBsDCCAVagAwIBAgIUH/qewwHO8uc6HmEUKNbLNmlwV0owCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjAxMDEwMDAwMDBaFw00NjAxMDEwMDAwMDBaMDYxFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRswGQYDVQQDDBJCbGlua3J1biBUZXN0IFJvb3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQyhMb8pP0VOcg5T2qxxgXDcXtTWTxUw5Tsaa6tWefZMvcNmOOmLYC2ulrQm/L2zRPgJ7CULh9ae6ZhMmNkwSopo0IwQDAPBgNVHRMBAf8EBTADAQH/MA4GA1UdDwEB/wQEAwIBBjAdBgNVHQ4EFgQUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIgW4+LLhq3pbkSgouzCCChImMp0fVINCV/BZIFKY2xBKYCIQD7R1S8BUV/X9zm36gnKw9rgncSzxExHodgZDMpRbJmkw==",
    "good": "MIIB9zCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/ViswCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yODEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASS5b48Mzdnxp3yQdO/g8Vdn1kAEAjQv0lhiFCbpFF5pudaO9zNKirT70i5bz+DznvtlUBde9BIolq7NPmWYPBko4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUUO8lJMIgu9j0H2T2SOltfPrrBLQwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDRwAwRAIgJ8rXpFs5rpEau/WwXbXkk0wapDsXLfo0KTH1xBEH7ZkCIEmkhe1obSQIqhXDekkVxmTUg2X/8BoNHmGlb84xJmdc",
    "long": "MIIB+DCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/ViwwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAATwYRE5twY22B0j8hozcCzyiXJ4pMTNx5LAb8LZ0IbT+oay+xmNVi1+2Foh+Va2wG8WOgyl4uk1NcOMo4MevMXoo4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUAdOLOsXRgpAZw7ur/Gmvzr+CuY8wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIhAN4wXeML3sZ+g5IVmelyOOSXnLL0ZUQHQtMoi2vMEwHcAiB/Z/3MqgUAoOfiWiZJ1KoUnyOwHgLrGFaKmCFaICmTOw==",
    "old": "MIIB9zCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vi0wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNTAxMDEwMDAwMDBaFw0yNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAATwEs66IInJmBbPdPeJYUsTdNyPUg43L4nsoXeud5QXzh5jZBzDJTuu2XZ2pWIk+1JuqRTc7FaWmD9F4+cl+3ILo4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUrKjP/bu8ZRX/g4BVl7W5FhB60z8wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDRwAwRAIgJqOMHvRLRIcGh/UInmrVM9DSmXkJxcErB6eYcCxWG0gCICTNqjZLzdPIVzuKUoQmEGuvM2xgywyFgX9J7e3983fQ",
    "other": "MIIB+TCCAaCgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vi4wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yODEyMDEwMDAwMDBaMDExFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRYwFAYDVQQDDA1vdGhlci5leGFtcGxlMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAESypJ8VCRWJDcYBMgWJ66yeG+EQm3KYOFVpIu5ibfPf1/ZxAeVSnpby4ASHW9j0fk9nUKE4ty9X20Zix1vNgqfqOBkDCBjTAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAYBgNVHREEETAPgg1vdGhlci5leGFtcGxlMB0GA1UdDgQWBBRUgv8QRgJy/uYNSTx2wlOGMrfyBDAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAKBggqhkjOPQQDAgNHADBEAiAIaVd96jd2mOQkroc3RHac+wqxV+CQCDa2dqzbtN4FkgIgdWcm5oCdwreaNilLpcraE5tDnqxveSQOASooX5fg46Y=",
    "self": "MIIBzDCCAXKgAwIBAgIUZNUZklN+ZXDvTNip4LDfYYmWtRMwCgYIKoZIzj0EAwIwLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDAeFw0yNjEyMDEwMDAwMDBaFw0yODEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQOou33qmHjnozFUaO3NAwa1dK0kEM1vgradKphV0CwgLMLrFid5XSSgAGKxbw3ZfB4Hvq/zTbLuRoZYeTvvjXto3AwbjAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFKfMF95JC2c8Bk4QUa/3BRvcr3p9MAoGCCqGSM49BAMCA0gAMEUCIQDCCQEjsjyaA/dVgjC50llAvkyvKweUJPkEbHTmVLLpYgIgARZA03u/3bE+b4gGpAYXWiFvH7UAkLL3ESwy0s82M/M=",
    "rsa": "MIIDeDCCAmCgAwIBAgIUUjdnwSTk5Rj6iYe1A+JOW3OozOUwDQYJKoZIhvcNAQELBQAwLzEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxFDASBgNVBAMMC3JzYS5leGFtcGxlMB4XDTI2MTIwMTAwMDAwMFoXDTI3MTIwMTAwMDAwMFowLzEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxFDASBgNVBAMMC3JzYS5leGFtcGxlMIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA6km4dA8S7AzWAXEO/Xn4pRCijTZabs12oLo65jP1kXywohwIQg0NZms7k6Y333sGL3C5aS3ROtAqC0H46l81xmZTVCKCJQwGatEMktFP5hTqt8OOuZ/novvzjYQQZo/6BcGyIjRiaa2ExHkt2BY0oyKqB/IagkUYCLwIvV3V33bAcUeF2R89kbyyrYCJn6M9he68hCNfri+kF6Ar8FWVhHk6mfsTr80nKmEnEf7ugzgRl/bVWm2gMUSBPhs9bospBwfMvxfgi7paaQUXkhjlHGC/Lq50/uoJw2fdB+EYviAP0kFgFokZl09j7jyLnFYhnqrsHZytLw+bcP0SGKxcdwIDAQABo4GLMIGIMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMDQGA1UdEQQtMCuCC3JzYS5leGFtcGxlgg0qLnJzYS5leGFtcGxlgQ1hQHJzYS5leGFtcGxlMB0GA1UdDgQWBBRVRgKXVUKCqx5Iou/GB/CEkyXSszANBgkqhkiG9w0BAQsFAAOCAQEAGHiPCL1CDFdrobO3qJs1M8DgtaM1okJuusaAlrw1Gd18uzTz4bwk4NJmjioFJMr2Jyt3+pJF6QC7unRamDJiQLXSURD+oUhmNRWkWV3Fp/Tp3Tx+ltxIDIGrQQb3ycHrK+X+Oqv8lEKYhDxFC89l/oFM0pEgdsReP3CggMqUOU7quSlgwEJ4WX44uMYQDHk8n1fXUpwDDpbf2ettTR9KB8Cz6ihB0WVWedSWaV/DcGpcSJAvX9PnA3+2nSKbQfOkJ8OV2Ay9v7pUuOGeNUvThen3ndZ6FtMyiz2fJBoGueIFyV0Cw6go6kwjfW11oLO2BAxIm1btFhTs1Evy8EjzVw==",
    "mid": "MIIB1zCCAXygAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vi8wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjAxMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMDgxFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMR0wGwYDVQQDDBRCbGlua3J1biBUZXN0IE1pZGRsZTBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABK94hEeW4RjdjmQtzGL0tWub84bmOzXZQjovRQgQs4X3GEvPD9fi6w8ycMnxg8HK6jPSuUWR1/DfNbf7hc87z+ujZjBkMBIGA1UdEwEB/wQIMAYBAf8CAQAwDgYDVR0PAQH/BAQDAgEGMB0GA1UdDgQWBBT+kUGAhqI2IcpA6Mk9hFY2jUehLjAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAKBggqhkjOPQQDAgNJADBGAiEAnTBdR+rd6Tlh0GIqVNTV+8tL7drvNxZ+896VtwNGcs8CIQCt1D5Zo17S6BGLQ5jVxUENa9cvs9JdyViRmUzllq75tg==",
    "under": "MIIB+TCCAaCgAwIBAgIUbrO93d3LDqEAbIK1Xp7Ro+FgkQIwCgYIKoZIzj0EAwIwODEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxHTAbBgNVBAMMFEJsaW5rcnVuIFRlc3QgTWlkZGxlMB4XDTI2MTIwMTAwMDAwMFoXDTI3MTIwMTAwMDAwMFowLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABExk3j4qiwO+vtW0PYqQOdmnEIsSgYn4TvhsT5jpFPs75u62/ICaGB87UprCpJgdhKBxfkQGJ3I7hgwTQwH3O+qjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBTW95buJ7q800gLza3J7h2Ef7P77TAfBgNVHSMEGDAWgBT+kUGAhqI2IcpA6Mk9hFY2jUehLjAKBggqhkjOPQQDAgNHADBEAiBNFp341RCKgFCTkd1dt2NQQYuoZ2xLltHbLCxVfxrFnAIgC1FZCGOgaSFA7BLt+rwl6l3pHWpVNKX9MuHCxspRd7Q=",
    "nosan": "MIIB2jCCAYCgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjAwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAR4K6XPyAz70d3AQVrdULJ9SgpQ8kr+r5MolDm5e3yhYh3AqO33seizCjaQGR9QNETDIxcIg726NP3TfViJFMeXo3UwczAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAdBgNVHQ4EFgQUbB9U3sPK1H0+dYg1YIMwwZk7/k0wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIhAOUnOZRSeZNDCT1Nd+z79UvENjXI0ALVqk8mBb2xQ/cgAiBTWh0TR+haFRab6JeQuF07+289qcPsMHDkzQo7ynQfAw==",
    "noeku": "MIIB4TCCAYegAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjEwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAARsLeKmrBYHIzz4bkEBpzKVhmUErXPGglnr3mYIuCRNasQAQamhUDE8qUS23TZsSwDE37KLUZO4IbaMVhgX3o/Jo3wwejAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFOh7r3/qTgrDOLqbddU01HDaJ+Y5MB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0gAMEUCIQDxRUDs9tdtOknllHaUXEbpRIBVp36XL2Uups2/sVbE+AIgIapBCG9aBSkkmngvxFXBnJK8KWILjT4WNIID3zTygQY=",
    "client": "MIIB+DCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjIwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAATzduRnZ5Zq1erwjH4RvGGSdQX0cVpiUwdsVFxftYLqPoxj4OtjmQGyMYO3MMvV+qTn8Clfa/IPnC8iLO9gUEZfo4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMCMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQU20rq3MpRRADLZpsoVjtUgMHIF/wwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIgBmt9FU8q27ZSUxRgnL/m2t2RiIIoCsC1GIW4dX+Y4CgCIQC2ABLrgP7qwUleuMX4uLI9Lgh49orXT+LpcUB1QuTPJg==",
    "caleaf": "MIIB/DCCAaGgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vj0wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAARXvhZNRtoQNW5dSSBmSRr30Zl5Qd5EmwkcGbb7rZIJdRlb3/RAyW0eUJtKtMLvSodZwA/EXlevN+4ymwgyO05Ao4GVMIGSMA8GA1UdEwEB/wQFMAMBAf8wDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUbfzDGQv3YzGrjwtwySjBSOADyUswHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSQAwRgIhAIluGNs9Tn+c+YfAE8uq+IFbvAWnaojTMegiBWcqhBrvAiEAgp9NQrjUgFA2B0DG73//1I1WyDYP+H07bzypZQPSnoo=",
    "crit": "MIICBzCCAa2gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjwwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASPzJjNK6RKrdH8NERkqMN0/4xKvPTA5DjRl7NOw6osytqouY+Ysd0y/hauyRgDqjqgQTfWDloSibXcVUOJ3tzuo4GhMIGeMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMA0GAyoDBAEB/wQDDAF4MBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUhhH3zst8xPYB7NMg945zX/gz3fUwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIhAN9jx0sJ2jEXIMYmOMHi2/UZ0NGZkPY+asc9dEkpVTpBAiAmp65CeIofazrtYw7D3LkaT3ClK6b4ILqiDugqFRUIwg==",
    "d825": "MIIB+DCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VkAwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yOTAzMDQwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQGL4TAtrIcbdQ9zO1v/VY0RpJrz92TsYUjJFjzMK282g+AFb6T6I9g3gc7fN8FxFbXaa7yVFn7nhhbMP1w6fB8o4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUIP/h2voEGoPnlkpFv8fFCiBe6wQwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIgNLb/FWfGEAumqDsomdDARjnhHcepjCVOY0HkKkjIlygCIQCWN43qWa7hzmQNTGV8t75yeVCNe6VOgmLkhTEanjHalA==",
    "d826": "MIIB9zCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VkEwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yOTAzMDYwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASyCwO58gyuNkdURKcxJx9an9kqFOQrUyWFHNWqfzFecl0NmKPLj9o/+qwAlMApREpTigedh8dnPH/wPGESPvh1o4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUn0+aAihrE5V4gmk0YxNo78DtmTEwHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDRwAwRAIgOnogeNfMf15TgTHzxZEUmbjHWvBKSEkRNsk5ehEez6wCICX3ZNem00D/8X9jd09ot4vJ1GJW3kJnm9AQX/mpxsOb",
    "ed": "MIIByDCCAW+gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VkMwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwKjAFBgMrZXADIQA1/AYAqWGlvKMgRtRC4wNAlgNfGayjBhX4V8BRA+dsCqOBkjCBjzAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFN+pjMnMMkjxJb0pbKT5nv2rq21YMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0cAMEQCIEyqDw8NYRzepA59zEAOd0ByIycqWQmQFaCDe+D3GrVBAiBgvLB+TbCtxRujsljPGwIcqhFsF5UM/EJpiDEGQS5cEA==",
    "future": "MIIB9zCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjswCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yODAxMDEwMDAwMDBaFw0yOTAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAT806tKRgEhY8zeZp69bJgWHFgvpcc7TMMZgDosGpfjhGRmU8b7axCI5cXJ8enOTQRmxFz3nZsI6vaXoxnyJQ63o4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUzpTMDr6rgVmzptjhMMy8LvbsHe4wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDRwAwRAIgHNts1uvIv03cDpChr1R6qCiuDmJ7mWS6ckN0PmfUiyoCIHJfgMTA65EW0t9gME6Jz/TrXGd2GGIf78D+ZAKIATad",
    "longeku": "MIIB4jCCAYegAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjUwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASzuKx3m5thUhWgFpW6Lft8uL7Tkf/r6uGciciDufgigP5X0awiRH4QW9rUZSM5nYYdxhutgwEL9NcbVgxfOZ8Bo3wwejAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFA9Bri/lSjP7viJEMsXqYOYJXGXRMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0kAMEYCIQCrhmJ+N8VFolKhmIrQemJeZElHuXlbLyqG335wMxuQxAIhALG3T3Br/++1R97bEDFBeHECy6AHmoahQdv5DQYQ/Hid",
    "nokus": "MIIB5zCCAY2gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vj8wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASCnFRPC495V6sFXPbt+h4YEKPJsdEhIG7+n98rkcMSZgGH401nghbmg+6EYz919/IGtXlQp1KIEikrQ1bh56RTo4GBMH8wDAYDVR0TAQH/BAIwADATBgNVHSUEDDAKBggrBgEFBQcDATAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFP/JpgsYCHi/68ljbITopQFh1M4aMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0gAMEUCIQCgn5FB+wznCmTHWUcf4Wad4+DF3rZTRTRfSXVM/mtcrgIgfbOeHjAaR8TYcHf0RGrscofV15D3hOm1Dq2NxMA5BJo=",
    "notca": "MIIB9zCCAZ2gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/Vj4wCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMCwxFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMREwDwYDVQQDDAhOb3QgQSBDQTBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABDuvaQz4kEih3PibDXSvgwXATda00DaOoZY7eIVT15DWoz+CSXrsDCsOz9iNH8yZjvNCfCQkj1WsZD9e6iy9J1ajgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBQKwcReqOK9uxLNJEuB+86/B8fCCDAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAKBggqhkjOPQQDAgNIADBFAiEA/aCX7Bzbd/va54rnOxua8QO3z2d58K0glh9xWg1jTJQCIDIHOTNFIDgGsNlSHfbu5VEJaBW5LzTIND8+WBV2WY5X",
    "oldeku": "MIIB4TCCAYegAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjMwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNTAxMDEwMDAwMDBaFw0yNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAARPZyypKVXUZy2ET1UGeuYB9kQLzgQBJX8NWiuoiK1knpYN9e6+kKdPw9lsHbmH0ZtWj0G8f2ZJeIX8p/w6VULHo3wwejAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFCGBVJ2sLx0EJraZQdszPI0al3uSMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0gAMEUCIA3ZF7scCzku4/wLhm06SYb7SyS0gLU709qEBSNfCc8uAiEA1kG53R6SOfGrD6z04vdCpkY6tilm6ORUIxrUuhvdnMs=",
    "oldlong": "MIIB+TCCAZ6gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjcwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0xNjAxMDEwMDAwMDBaFw0yNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAT9rW99qOzkIaN4eLW7j2ro0bbqZS/pipS3hDdk/USzeTKCCM5jZ0s/2AjgVaWt5K79Nd9liyX0nNO0ldl1jYqoo4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUllVqQ/vJGLAqVolh/XVHTXQ3T20wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSQAwRgIhAMY1xnRldvgFgK9AIuuCCYJBBuz2icBf2Z8D/9UzKJwvAiEAmDBxO1J+C7GTCg+xlv+1c33EUVkUtvPkGO595+zgFHM=",
    "othereku": "MIIB2zCCAYGgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjQwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQX8njVED4O7R/JMD8GzFWozl/R6dCYtAQW5ApWRkn7he70fgCaztjc7Mxv+WH87z2hUSAX85x6w7/gDVezYvfJo3YwdDAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDAUBgNVHREEDTALggliLmV4YW1wbGUwHQYDVR0OBBYEFFjsx9XO1maErT3071vxNFtM2ATmMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMCA0gAMEUCIQDnDSMdLv/nk8EWcGC6zau+h4q5mpTkDh1J68aIoE/sFQIgSNwd7LjoiUuZ6cQW42X28jOm3cFf5Ki2l25uiTuFb9Y=",
    "otherlong": "MIIB8jCCAZigAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjYwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0zNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAATaLWF4jU0k/tBHEcuPjmYFgVgdPgiL48RWNst8Ed8sORI/58wiJY/WE9ggyghwxvtBFSj/3PXLET7OnyPbdvvko4GMMIGJMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBQGA1UdEQQNMAuCCWIuZXhhbXBsZTAdBgNVHQ4EFgQUwShQT0P3w29Y0yPS0B4yyDopv48wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSAAwRQIgDmv4UbimfPdUI+C3QMTHk/1DPtYKbBDnnPMyo+KVAtUCIQDiom3Vu0bBlZXcGoGKvtcxk3s01CSPfpntudA2H+77wg==",
    "p384": "MIICFDCCAbugAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjowCgYIKoZIzj0EAwMwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwdjAQBgcqhkjOPQIBBgUrgQQAIgNiAAR4sEqwNBBfOtT8EwQ2PUZYK/4xBwssea0o0GRYcF0E0QGa7P3UmZ0PUuS55Bc9CKdY8+ciNl1UW++9nDxSpl3oTgC/7BYo2Mh5aDP4JquOoe0NInHaOfgElzA7c18W/NGjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBQNB86zNTj4QKCwavOfNNc2cBjkbzAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAKBggqhkjOPQQDAwNHADBEAiAVMP74CyIDZI+aIYKJGyZfsMfRPKuNjYu49CTWrOKn1QIgbvExGzpShygj7fSEh83GoH/nlcLLLAuBWVLj0M15ssQ=",
    "p521": "MIICOzCCAeGgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VkIwCgYIKoZIzj0EAwQwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwgZswEAYHKoZIzj0CAQYFK4EEACMDgYYABAEeD064Sr0PW1OZmeUsBh47+QPOmHFPMqv8uPDZDrqxPgCMXNMsUbLAzAjTPC65JXZRigkXPRvSBTI+JZ/D0wWXFgHtnJbSXgQBmFAD9OW9WEmV9cm5lkV2ed6vdcsTgEmw7bhE3RoQchYEym/Hk0jRMmMS1dFbpmx8noXU6ubTpcJi76OBkjCBjzAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFBxZk46OeN80LwdOspmy0lMJYvHKMB8GA1UdIwQYMBaAFFe4fAo4uKJIFe3ABApzpwF/aQETMAoGCCqGSM49BAMEA0gAMEUCICSnlvATlFvBSnLgqeU9m4Bw7CoDhoxT4PH5CsZYej29AiEA1ztijPNMbXdOPD8Nbg3sNINW5QFcwtfvffz47xy6YTo=",
    "selfold": "MIIByzCCAXKgAwIBAgIULaCnZAK81O8bl9oyzC6IFXMasegwCgYIKoZIzj0EAwIwLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDAeFw0yNTAxMDEwMDAwMDBaFw0yNjAxMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQOou33qmHjnozFUaO3NAwa1dK0kEM1vgradKphV0CwgLMLrFid5XSSgAGKxbw3ZfB4Hvq/zTbLuRoZYeTvvjXto3AwbjAMBgNVHRMBAf8EAjAAMA4GA1UdDwEB/wQEAwIHgDATBgNVHSUEDDAKBggrBgEFBQcDATAaBgNVHREEEzARgglsb2NhbGhvc3SHBH8AAAEwHQYDVR0OBBYEFKfMF95JC2c8Bk4QUa/3BRvcr3p9MAoGCCqGSM49BAMCA0cAMEQCICAIg0xpKz1I10z2YwKdcO+LVpW1aam8d3Llc+2DDIYHAiBaJeu9m3R2UriOvKbMNsNw2SZr/FMJnjF+61Xlrd1EGA==",
    "sha1": "MIIB9jCCAZ2gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjkwCQYHKoZIzj0EATA2MRcwFQYDVQQKDA5CbGlua3J1biBUZXN0czEbMBkGA1UEAwwSQmxpbmtydW4gVGVzdCBSb290MB4XDTI2MTIwMTAwMDAwMFoXDTI3MTIwMTAwMDAwMFowLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABAo97vaXmMH7493VC58lzay8SlJ8hj0zDwaQ2O5yrR15ulTgYVR8eT3NYICUL5CAAegrwPOvSjOAuJPxNf1op3WjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBRR/dMbg3xB2++PHwHAnZtEDDXyezAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAJBgcqhkjOPQQBA0gAMEUCIDcZhu1al1ftgWz/Ral6s6kFlJ8+LHaJedWtny1pyzUUAiEA8vktWy5YXNX6iZmETvUsPpCbclrg9ka7JHwSfm/QTPQ=",
    "undernot": "MIIB7jCCAZSgAwIBAgIUFdhlDyl343ECAQ+tbKT7TXpodCswCgYIKoZIzj0EAwIwLDEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxETAPBgNVBAMMCE5vdCBBIENBMB4XDTI2MTIwMTAwMDAwMFoXDTI3MTIwMTAwMDAwMFowLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABDthk/WtgzV3d12/wGhlHj624MyK1oNejWLfvxCOPNdMJb5pbHg4poO9kKaceI/ghK8j1CKLibSsdpJZyk8X7bCjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBQeH0kps6xOnawiIw1vpp/dYtLOaDAfBgNVHSMEGDAWgBQKwcReqOK9uxLNJEuB+86/B8fCCDAKBggqhkjOPQQDAgNIADBFAiBUowvKrZn2m36xL+/W8HEVBO/6kroVuH2fYPvyu0oHVwIhALAxb4LKsefdT5gUKPdQ+TE3tqvbc/JYF4p8zVVQ2qRG",
    "v1": "MIIBqDCCAU2gAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VkUwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQiY/rr5cq/0bDvGhVAjcO/j5kSW4MevOhSzoJY1bt0/ADXi7jDCqBSI5dnN61KZ4do5hHSWZk0J2hpRBmUkt+vo0IwQDAdBgNVHQ4EFgQUhwCIo+Pklgq8sxzHFHkvgpZOCu0wHwYDVR0jBBgwFoAUV7h8Cji4okgV7cAECnOnAX9pARMwCgYIKoZIzj0EAwIDSQAwRgIhAND6wJuASOezIO9dG7d1J8LxMGt5bjGYcSY/9fMBA/IXAiEAuJpkbe7hn0I11ls6E+1NPTvUo4Re21DAjyirReLpy+o=",
    "weak": "MIICPzCCAeWgAwIBAgIUabhIsarDw6+gfz2YVbwq/hQ/VjgwCgYIKoZIzj0EAwIwNjEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxGzAZBgNVBAMMEkJsaW5rcnVuIFRlc3QgUm9vdDAeFw0yNjEyMDEwMDAwMDBaFw0yNzEyMDEwMDAwMDBaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwgZ8wDQYJKoZIhvcNAQEBBQADgY0AMIGJAoGBAKbCc4pxXdzWsAvpjqXsUvuPWlbuRiUp/k8pEymBjgbUlSZdogJtnxgxD+wuqlM3sv2pLMK8/NeBkxhqObI8JUP2fRwpt5p2U5dWgzk1zBidDl+BZS51GMDgBjfOHMjk1P9/oegyqMMCjzfSqkcGZ5/LaYEVYgn9ZwNxutV6dmSZAgMBAAGjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBTEDgpCQeJn/U2b4IpqeC8UUlP7zzAfBgNVHSMEGDAWgBRXuHwKOLiiSBXtwAQKc6cBf2kBEzAKBggqhkjOPQQDAgNIADBFAiBpUcKKxUuUNW8KkJJnUbWiC8h2WmKt31iKaXG7DG64LwIhAO4CJZhjpiYbfF8F0hh/1YZ/9gnXZ2f23VIr8rQYjvC2",
    "odd": "MIICPTCCAeOgAwIBAgIUSSYkZNwok9qhm0mCx6sP2Q6VeXswCgYIKoZIzj0EAwMwVDELMAkGA1UEBhMCQlIxFzAVBgNVBAoTDk9kZCAgIE5hbWUgTHRkMRAwDgYDVQQLFAdVbml0IMfDMRowGAYJKoZIhvcNAQkBFgthQEIuZXhhbXBsZTAeFw0yNzAxMDEwMTAxNDVaFw0zNTAzMjAwMTAxNDVaMFQxCzAJBgNVBAYTAkJSMRcwFQYDVQQKEw5PZGQgICBOYW1lIEx0ZDEQMA4GA1UECxQHVW5pdCDHwzEaMBgGCSqGSIb3DQEJARYLYUBCLmV4YW1wbGUwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAAQq69KN8XAfKFB0ICaAM6KZjZ+9XddBcwdcSNpcqywvJ7h9nqcHMDV78G4gc/FKLG7NmeQNlCcuCOEsLABM8m+no4GSMIGPMAwGA1UdEwQFMAMBAf8wYAYDVR0RBFkwV4ELeEB5LmV4YW1wbGWCDSoub2RkLmV4YW1wbGWCDU1peGVkLkV4YW1wbGWHBAoAAAGHECABDbgAAAAAAAAAAAAAAAGGEmh0dHBzOi8vdS5leGFtcGxlLzAdBgNVHQ4EFgQUjS39Q0vj0geVc/34223UFc+YPZowCgYIKoZIzj0EAwMDSAAwRQIgLCKn6FA1A/ZxchU6++ZONRSBf5Exq7KzjXsdQ8Zj+2ICIQDzO7qLObhQG5Uef/ObOndS+IQTjhPtz92YLX7kQcVxgw==",
    "pss": "MIIDGjCCAc6gAwIBAgIUTtnjfYpC5qKmPkwOPnkqiHOniZ0wQQYJKoZIhvcNAQEKMDSgDzANBglghkgBZQMEAgEFAKEcMBoGCSqGSIb3DQEBCDANBglghkgBZQMEAgEFAKIDAgEgMC8xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRQwEgYDVQQDDAtyc2EuZXhhbXBsZTAeFw0yNzAxMDEwMTAyMDhaFw0yNzEwMjgwMTAyMDhaMC0xFzAVBgNVBAoMDkJsaW5rcnVuIFRlc3RzMRIwEAYDVQQDDAlsb2NhbGhvc3QwWTATBgcqhkjOPQIBBggqhkjOPQMBBwNCAASS5b48Mzdnxp3yQdO/g8Vdn1kAEAjQv0lhiFCbpFF5pudaO9zNKirT70i5bz+DznvtlUBde9BIolq7NPmWYPBko4GSMIGPMAwGA1UdEwEB/wQCMAAwDgYDVR0PAQH/BAQDAgeAMBMGA1UdJQQMMAoGCCsGAQUFBwMBMBoGA1UdEQQTMBGCCWxvY2FsaG9zdIcEfwAAATAdBgNVHQ4EFgQUUO8lJMIgu9j0H2T2SOltfPrrBLQwHwYDVR0jBBgwFoAUVUYCl1VCgqseSKLvxgfwhJMl0rMwQQYJKoZIhvcNAQEKMDSgDzANBglghkgBZQMEAgEFAKEcMBoGCSqGSIb3DQEBCDANBglghkgBZQMEAgEFAKIDAgEgA4IBAQCKG/j5MUGzlR87KQhczIKgcIKqzwuhiUbcEwXwOMUmlEyLJloQdZm/8bvGrkB7EiP0vuVyeY1GGc9p58IV12qneCkF00tFcrwoN91c4lKJWjw9uQ3xAV2/3mKtS+QoNrkSEA0PrxJoLhwX7OxijwCXnJRo36frccNqnM65ouCKm3sIjftf76lxex6MXIZ7O7wYaBOFFOm6HiSJ1ClHqIw1lRhr2WlQqS2Soj6eMUEnQnw9FMSvN7plUmPvlIY80zWdeE+CbOj7l9c+RBj7EkQutVimxfUdBOEkYJjyF0V3GF10rtI/5bqxJ8vU9TpC0TXz1jQcKY8tXxZnLDj8rpws",
    "byrsa": "MIICsjCCAZqgAwIBAgIUTWOr5hlwenoriRLDrnY9nudMgX0wDQYJKoZIhvcNAQEMBQAwLzEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxFDASBgNVBAMMC3JzYS5leGFtcGxlMB4XDTI3MDEwMTAxMDIwOFoXDTI3MTAyODAxMDIwOFowLTEXMBUGA1UECgwOQmxpbmtydW4gVGVzdHMxEjAQBgNVBAMMCWxvY2FsaG9zdDBZMBMGByqGSM49AgEGCCqGSM49AwEHA0IABJLlvjwzN2fGnfJB07+DxV2fWQAQCNC/SWGIUJukUXmm51o73M0qKtPvSLlvP4POe+2VQF170EiiWrs0+ZZg8GSjgZIwgY8wDAYDVR0TAQH/BAIwADAOBgNVHQ8BAf8EBAMCB4AwEwYDVR0lBAwwCgYIKwYBBQUHAwEwGgYDVR0RBBMwEYIJbG9jYWxob3N0hwR/AAABMB0GA1UdDgQWBBRQ7yUkwiC72PQfZPZI6W18+usEtDAfBgNVHSMEGDAWgBRVRgKXVUKCqx5Iou/GB/CEkyXSszANBgkqhkiG9w0BAQwFAAOCAQEAdvGd3KpH8g0Tlbw49YcqVxAqaug1PIDSI0x/y7AkHOqDBMFLjbmBzc7Tj0e3B6HoBnL6EUNWhPjBAUuiZ+NpaYPcgxrKSIZfPEAyvfjHarYmfGjTTBJszAuJBDYirrgB9jUK1ePIjYS3iyODZ4czaWqUo0uU/+rwBG+DJ9mgMs6xA4LJqr4fqQsoxuEYjov//7aUg4B8INXeDtqiCNsvCeCQgusm5ZjMoTUl4049kAJc9hkW3uKdMg+8EfypekfYchsbZbkVty/QbsP5iS3n2tTaMrDvVBPFAN7yC/6BdlNt9qHNgxEpFYqJJW2P9iT2Lga+iQ4TDjxS23qbcWqmzA==",
]
func cert(_ n: String) -> SecCertificate { SecCertificateCreateWithData(nil, Data(base64Encoded: pems[n]!)! as CFData)! }
func show(_ e: Error?) {
    guard let n = e as NSError? else { return }
    print("   \(n.domain) \(n.code) \(n.localizedDescription)")
    for (k, v) in n.userInfo.sorted(by: { $0.key < $1.key }) where k != "NSLocalizedDescription" {
        if let u = v as? NSError { print("     \(k): \(u.domain) \(u.code) \(u.localizedDescription)"); for (k, v) in u.userInfo.sorted(by: { $0.key < $1.key }) where k != "NSLocalizedDescription" { print("        \(k): \(String(describing: v))") } }
        else { print("     \(k): \(v)") }
    }
}
func judge(_ what: String, _ chain: [String], _ policy: SecPolicy, _ anchors: [String]?, only: Bool? = nil, at: String? = nil) {
    var t: SecTrust?
    let r = SecTrustCreateWithCertificates(chain.map(cert) as CFArray, policy, &t)
    guard let t else { return print("\(what): \(r) nil") }
    if let anchors { SecTrustSetAnchorCertificates(t, anchors.map(cert) as CFArray) }
    if let only { SecTrustSetAnchorCertificatesOnly(t, only) }
    SecTrustSetVerifyDate(t, then)
    if let at { SecTrustSetVerifyDate(t, ISO8601DateFormatter().date(from: at)! as CFDate) }
    var before = SecTrustResultType.invalid, after = before
    SecTrustGetTrustResult(t, &before)
    var e: CFError?
    let ok = SecTrustEvaluateWithError(t, &e)
    SecTrustGetTrustResult(t, &after)
    print("\(what): \(r) \(before.rawValue) \(ok) \(after.rawValue) chain \((SecTrustCopyCertificateChain(t) as? [SecCertificate])?.map { (SecCertificateCopySubjectSummary($0) as String?) ?? "nil" } ?? [])")
    show(e)
}
func result(_ t: SecTrust) { guard let d = SecTrustCopyResult(t) as? [String: Any] else { return print("no result") }; for (k, v) in d.sorted(by: { $0.key < $1.key }) where k != "TrustEvaluationDate" && k != "TrustEvaluationID" { print("    \(k): \(v)".replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: " +", with: " ", options: .regularExpression)) } }
func say(_ e: Error?) { guard let n = e as NSError? else { return }; print("   \(n.domain) \(n.code) \(n.localizedDescription)"); if let u = n.userInfo[NSUnderlyingErrorKey] as? NSError { print("    \(u.localizedDescription)") } }
func details(_ what: String, _ chain: [String], _ anchors: [String]?) { var t: SecTrust?; SecTrustCreateWithCertificates(chain.map(cert) as CFArray, SecPolicyCreateSSL(true, "localhost" as CFString), &t); SecTrustSetVerifyDate(t!, then); if let anchors { SecTrustSetAnchorCertificates(t!, anchors.map(cert) as CFArray) }; var e: CFError?; print(what, SecTrustEvaluateWithError(t!, &e)); result(t!) }
func trust(_ c: [String], _ p: SecPolicy, _ a: [String]?) -> SecTrust { var t: SecTrust?; SecTrustCreateWithCertificates(c.map(cert) as CFArray, p, &t); SecTrustSetVerifyDate(t!, then); if let a { SecTrustSetAnchorCertificates(t!, a.map(cert) as CFArray) }; return t! }
func type(_ t: SecTrust) -> UInt32 { var r = SecTrustResultType.invalid; SecTrustGetTrustResult(t, &r); return r.rawValue }
let ssl = SecPolicyCreateSSL(true, "localhost" as CFString), any = SecPolicyCreateSSL(true, nil), basic = SecPolicyCreateBasicX509()
do {
    judge("good no anchor", ["good"], ssl, nil)
    judge("good+ca no anchor", ["good", "ca"], ssl, nil)
    judge("good anchored", ["good"], ssl, ["ca"])
    judge("good+ca anchored", ["good", "ca"], ssl, ["ca"])
    judge("good anchored not only", ["good"], ssl, ["ca"], only: false)
    judge("good nil name", ["good"], any, ["ca"])
    judge("good basic", ["good"], basic, ["ca"])
    judge("long", ["long"], ssl, ["ca"])
    judge("long basic", ["long"], basic, ["ca"])
    judge("old", ["old"], ssl, ["ca"])
    judge("old then", ["old"], ssl, ["ca"], at: "2025-06-01T00:00:00Z")
    judge("old no anchor", ["old"], ssl, nil)
    judge("other", ["other"], ssl, ["ca"])
    judge("other no anchor", ["other"], ssl, nil)
    judge("other basic", ["other"], basic, ["ca"])
    judge("self", ["self"], ssl, nil)
    judge("self anchored", ["self"], ssl, ["self"])
    judge("rsa", ["rsa"], SecPolicyCreateSSL(true, "rsa.example" as CFString), ["rsa"])
    judge("rsa star", ["rsa"], SecPolicyCreateSSL(true, "a.rsa.example" as CFString), ["rsa"])
    judge("rsa star star", ["rsa"], SecPolicyCreateSSL(true, "a.b.rsa.example" as CFString), ["rsa"])
    judge("under", ["under"], ssl, ["ca"])
    judge("under+mid", ["under", "mid"], ssl, ["ca"])
    judge("under+mid+ca", ["under", "mid", "ca"], ssl, ["ca"])
    judge("under mid anchored", ["under"], ssl, ["mid"])
    judge("mid+under", ["mid", "under"], ssl, ["ca"])
    judge("nosan", ["nosan"], ssl, ["ca"])
    judge("noeku", ["noeku"], ssl, ["ca"])
    judge("client", ["client"], ssl, ["ca"])
    judge("client as client", ["client"], SecPolicyCreateSSL(false, nil), ["ca"])
    judge("empty anchors", ["good"], ssl, [])
    judge("old other", ["old"], SecPolicyCreateSSL(true, "x.example" as CFString), ["ca"])
    judge("ca basic", ["ca"], basic, ["ca"])
    judge("ca basic none", ["ca"], basic, nil)
    var none: SecTrust?
    print(SecTrustCreateWithCertificates([] as CFArray, ssl, &none), none == nil)
    var one: SecTrust?
    print(SecTrustCreateWithCertificates(cert("good"), ssl, &one), one != nil, abs(SecTrustGetVerifyTime(one!) - CFAbsoluteTimeGetCurrent()) < 5)
    SecTrustSetVerifyDate(one!, then)
    print(SecTrustGetCertificateCount(one!))
    var exc = SecTrustCopyExceptions(one!)
    print(exc != nil, SecTrustSetExceptions(one!, exc))
    var e: CFError?
    print(SecTrustEvaluateWithError(one!, &e)); show(e)
    for n in ["good", "rsa", "ca", "self"] {
        let c = cert(n)
        var name: CFString?
        print(n, SecCertificateCopySubjectSummary(c) as String? ?? "nil", SecCertificateCopyCommonName(c, &name), name as String? ?? "nil")
        print(" serial", (SecCertificateCopySerialNumberData(c, nil)! as Data).count, "data", SecCertificateCopyData(c) as Data == Data(base64Encoded: pems[n]!)!)
        print(" issuer", (SecCertificateCopyNormalizedIssuerSequence(c)! as Data).base64EncodedString())
        print(" subject", (SecCertificateCopyNormalizedSubjectSequence(c)! as Data).base64EncodedString())
        var mails: CFArray?
        print(" mails", SecCertificateCopyEmailAddresses(c, &mails), mails as? [String] ?? [])
        let k = SecCertificateCopyKey(c)!, a = SecKeyCopyAttributes(k)! as! [String: Any]
        print(" key", SecKeyGetBlockSize(k), a[kSecAttrKeyType as String] ?? "nil", a[kSecAttrKeySizeInBits as String] ?? "nil", a[kSecAttrKeyClass as String] ?? "nil", (SecKeyCopyExternalRepresentation(k, nil)! as Data).count)
        print(" keys", a.keys.sorted())
    }
    print(SecCertificateCreateWithData(nil, Data([1, 2, 3]) as CFData) == nil, CFEqual(cert("good"), cert("good")), CFEqual(cert("good"), cert("ca")))
    print(SecCopyErrorMessageString(-67843, nil) as String? ?? "nil", "|", SecCopyErrorMessageString(-67818, nil) as String? ?? "nil", "|", SecCopyErrorMessageString(-25300, nil) as String? ?? "nil", "|", SecCopyErrorMessageString(-1, nil) as String? ?? "nil")
    print(SecPolicyCopyProperties(ssl) as Any)
    print(SecPolicyCopyProperties(basic) as Any)
    print(CFCopyTypeIDDescription(SecTrustGetTypeID()) as String, CFCopyTypeIDDescription(SecCertificateGetTypeID()) as String, CFCopyTypeIDDescription(SecPolicyGetTypeID()) as String, CFCopyTypeIDDescription(SecKeyGetTypeID()) as String)
}
do {
    for n in ["oldeku", "othereku", "longeku", "otherlong", "oldlong", "weak", "sha1", "p384", "future", "crit", "caleaf", "nokus", "d825", "d826", "p521", "ed", "v1"] { judge(n, [n], ssl, ["ca"]); judge(n + " basic", [n], basic, ["ca"]) }
    judge("selfold", ["selfold"], ssl, nil)
    judge("selfold anchored", ["selfold"], ssl, ["selfold"])
    judge("self other", ["self"], SecPolicyCreateSSL(true, "x.example" as CFString), nil)
    judge("self other anchored", ["self"], SecPolicyCreateSSL(true, "x.example" as CFString), ["self"])
    judge("undernot", ["undernot", "notca"], ssl, ["ca"])
    judge("undernot anchored", ["undernot"], ssl, ["notca"])
    judge("good ip", ["good"], SecPolicyCreateSSL(true, "127.0.0.1" as CFString), ["ca"])
    judge("good LOCALHOST.", ["good"], SecPolicyCreateSSL(true, "LOCALHOST." as CFString), ["ca"])
    judge("good ca other", ["good", "ca"], SecPolicyCreateSSL(true, "x.example" as CFString), nil)
    judge("good+junk", ["good", "self", "rsa", "ca"], ssl, ["ca"])
    judge("old+ca", ["old", "ca"], ssl, nil)
    judge("long+ca", ["long", "ca"], ssl, nil)
    judge("noeku+ca", ["noeku", "ca"], ssl, nil)
    judge("longother", ["long"], SecPolicyCreateSSL(true, "x.example" as CFString), ["ca"])
    judge("under expired mid", ["under", "mid"], ssl, ["ca"], at: "2026-12-15T00:00:00Z")
    judge("under later", ["under", "mid"], ssl, ["ca"], at: "2037-12-15T00:00:00Z")
    judge("under much later", ["under", "mid"], ssl, ["ca"], at: "2047-12-15T00:00:00Z")
}
do {
    for n in ["long", "noeku", "client", "weak", "sha1", "crit", "v1", "ed", "oldeku"] { details(n, [n], ["ca"]) }
    details("undernot", ["undernot", "notca"], ["ca"]); details("good ca", ["good", "ca"], nil); details("self", ["self"], nil)
}
do {
    let o = cert("odd")
    print(SecCertificateCopySubjectSummary(o) as String? ?? "nil")
    var name: CFString?
    print(SecCertificateCopyCommonName(o, &name), name as Any)
    print((SecCertificateCopyNormalizedSubjectSequence(o)! as Data).map { String(format: "%02x", $0) }.joined())
    var mails: CFArray?
    print(SecCertificateCopyEmailAddresses(o, &mails), mails as? [String] ?? [])
    print(String(describing: o).replacingOccurrences(of: "0x[0-9a-f]+", with: "0x", options: .regularExpression))
    if #available(iOS 18, macOS 15, *) { print(SecCertificateCopyNotValidBeforeDate(o) as Any, SecCertificateCopyNotValidAfterDate(o) as Any) }
    for h in ["a.odd.example", "odd.example", "a.b.odd.example", "mixed.example", "MIXED.example", "10.0.0.1", "2001:db8::1", "[2001:db8::1]", "2001:0db8:0:0::1", "10.0.0.2", "", "*.odd.example", "x@y.example"] { var e: CFError?; let t = trust(["odd"], SecPolicyCreateSSL(true, h as CFString), ["odd"]); print("name", h, SecTrustEvaluateWithError(t, &e)); say(e) }
    for (n, c, a) in [("pss", ["pss"], ["rsa"]), ("byrsa", ["byrsa"], ["rsa"]), ("pss basic", ["pss"], ["rsa"])] { var e: CFError?; let t = trust(c, n.contains("basic") ? basic : ssl, a); print(n, SecTrustEvaluateWithError(t, &e), type(t)); say(e) }
    // Results and exceptions
    let t1 = trust(["good"], ssl, nil)
    print("count", SecTrustGetCertificateCount(t1)); result(t1)
    let t2 = trust(["old"], SecPolicyCreateSSL(true, "x.example" as CFString), ["ca"]); var e: CFError?
    print(SecTrustEvaluateWithError(t2, &e), type(t2)); result(t2)
    let ex = SecTrustCopyExceptions(t2)! as Data
    print("exceptions", SecTrustSetExceptions(t2, ex as CFData), type(t2)); e = nil; print(SecTrustEvaluateWithError(t2, &e), type(t2)); say(e); result(t2)
    print("none", SecTrustSetExceptions(t2, nil), type(t2))
    let t3 = trust(["old"], SecPolicyCreateSSL(true, "x.example" as CFString), nil); print("less excused", SecTrustSetExceptions(t3, ex as CFData), type(t3)); e = nil; print(SecTrustEvaluateWithError(t3, &e)); say(e)
    let t4 = trust(["good"], SecPolicyCreateSSL(true, "x.example" as CFString), ["ca"]); print("other certificate", SecTrustSetExceptions(t4, ex as CFData), type(t4))
    print("junk", SecTrustSetExceptions(t4, Data([1, 2, 3]) as CFData), type(t4))
    let t5 = trust(["good"], ssl, ["ca"]); print("good", type(t5), (SecTrustCopyExceptions(t5) as Data?) != nil); result(t5)
    // Policies, dates, keys
    var ps: CFArray?
    print(SecTrustCopyPolicies(t5, &ps), (ps as? [SecPolicy])?.count ?? -1)
    print(SecTrustSetPolicies(t5, [basic, SecPolicyCreateSSL(true, "y.example" as CFString)] as CFArray), type(t5)); e = nil; print(SecTrustEvaluateWithError(t5, &e)); say(e)
    print(SecTrustSetPolicies(t5, basic), type(t5))
    let now = SecTrustGetVerifyTime(t5); print(abs(now - CFAbsoluteTimeGetCurrent()) < 5)
    SecTrustSetVerifyDate(t5, Date(timeIntervalSinceReferenceDate: 1000) as CFDate); print(SecTrustGetVerifyTime(t5), type(t5))
    print(SecTrustCopyKey(t5) != nil, (SecKeyCopyExternalRepresentation(SecTrustCopyKey(t5)!, nil) as Data?)?.count ?? -1)
    var custom: CFArray?
    print(SecTrustCopyCustomAnchorCertificates(t5, &custom), (custom as? [SecCertificate])?.count ?? -1)
    custom = nil; print(SecTrustCopyCustomAnchorCertificates(t1, &custom), custom == nil)
    var allowed: DarwinBoolean = false
    print(SecTrustGetNetworkFetchAllowed(t5, &allowed), allowed, SecTrustSetNetworkFetchAllowed(t5, false), SecTrustGetNetworkFetchAllowed(t5, &allowed), allowed)
    let q = DispatchQueue(label: "q"), done = DispatchSemaphore(value: 0)
    q.async { print("async", SecTrustEvaluateAsyncWithError(t1, q) { t, good, e in print("answer", t === t1, good); say(e); done.signal() }) }
    done.wait()
    print(SecPolicyCopyProperties(SecPolicyCreateSSL(false, "h" as CFString)) as Any)
    print(SecPolicyCopyProperties(SecPolicyCreateSSL(true, nil)) as Any)
    print(SecPolicyCopyProperties(SecPolicyCreateRevocation(CFOptionFlags(kSecRevocationUseAnyAvailableMethod))!) as Any)
    print(SecPolicyCreateWithProperties(kSecPolicyAppleSSL, [kSecPolicyName: "n"] as CFDictionary).flatMap { SecPolicyCopyProperties($0) } as Any)
    print(kSecPolicyAppleX509Basic, kSecPolicyAppleSSL, kSecPolicyOid, kSecPolicyName, kSecPolicyClient, kSecPolicyRevocationFlags, kSecTrustEvaluationDate, kSecTrustResultValue, kSecTrustExtendedValidation, kSecTrustOrganizationName, kSecTrustRevocationChecked)
    for c: OSStatus in [0, -50, -4, -25299, -25300, -25291, -25293, -25308, -34018, -128, -26275, -67808, -67843, -67818, -67602, -67609, -25318, -67901, -25317, -61, 1] { print(c, SecCopyErrorMessageString(c, nil) as String? ?? "nil") }
}
