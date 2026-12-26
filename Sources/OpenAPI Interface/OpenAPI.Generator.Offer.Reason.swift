extension OpenAPI.Generator.Offer {

    enum Reason: String, Swift.Error {

        case streams = "its reply is a stream"

        case takesAddress = "its address is an argument"

        case takesFile = "it takes a file"

        case takesBytes = "it takes bytes"

        case takesOtherwise = "it takes a body that is neither JSON nor a form"

        case answersOtherwise = "its reply is neither JSON nor text"
    }
}
