extension Fixture {
    static let complete = Fixture(
        testDescription: "a document with every field",
        text: #"""
            {
                "openapi": "3.1.0",
                "info": {
                    "title": "Shop",
                    "summary": "s",
                    "description": "d",
                    "termsOfService": "https://a.example/terms",
                    "contact": {
                        "name": "n",
                        "url": "https://a.example",
                        "email": "a@a.example"
                    },
                    "license": {
                        "name": "MIT",
                        "identifier": "MIT"
                    },
                    "version": "1"
                },
                "jsonSchemaDialect": "https://json-schema.org/draft/2020-12/schema",
                "servers": [
                    {
                        "url": "https://{region}.a.example",
                        "description": "d",
                        "variables": {
                            "region": {
                                "enum": [
                                    "eu",
                                    "us"
                                ],
                                "default": "eu",
                                "description": "d"
                            }
                        }
                    }
                ],
                "paths": {
                    "/items/{id}": {
                        "summary": "s",
                        "description": "d",
                        "get": {
                            "tags": [
                                "t"
                            ],
                            "summary": "s",
                            "description": "d",
                            "externalDocs": {
                                "description": "d",
                                "url": "https://a.example/d"
                            },
                            "operationId": "item",
                            "parameters": [
                                {
                                    "$ref": "#/components/parameters/id"
                                },
                                {
                                    "name": "fields",
                                    "in": "query",
                                    "description": "d",
                                    "required": false,
                                    "deprecated": true,
                                    "allowEmptyValue": false,
                                    "style": "deepObject",
                                    "explode": true,
                                    "allowReserved": false,
                                    "schema": {
                                        "type": "array",
                                        "items": {
                                            "type": "string"
                                        }
                                    },
                                    "example": null
                                }
                            ],
                            "responses": {
                                "200": {
                                    "$ref": "#/components/responses/item"
                                },
                                "4XX": {
                                    "description": "refused"
                                },
                                "default": {
                                    "description": "other"
                                },
                                "x-kept": 1
                            },
                            "deprecated": false,
                            "security": [
                                {},
                                {
                                    "key": [],
                                    "login": [
                                        "read"
                                    ]
                                }
                            ],
                            "servers": [
                                {
                                    "url": "/"
                                }
                            ]
                        },
                        "post": {
                            "requestBody": {
                                "description": "d",
                                "content": {
                                    "multipart/form-data": {
                                        "schema": {
                                            "type": "object"
                                        },
                                        "encoding": {
                                            "file": {
                                                "contentType": "image/png",
                                                "headers": {
                                                    "X-A": {
                                                        "description": "d",
                                                        "required": true,
                                                        "deprecated": false,
                                                        "style": "simple",
                                                        "explode": false,
                                                        "schema": {
                                                            "type": "string"
                                                        },
                                                        "example": "e"
                                                    }
                                                },
                                                "style": "form",
                                                "explode": true,
                                                "allowReserved": true
                                            }
                                        }
                                    }
                                },
                                "required": true
                            },
                            "responses": {
                                "201": {
                                    "description": "made",
                                    "headers": {
                                        "Location": {
                                            "content": {
                                                "text/plain": {
                                                    "example": "e"
                                                }
                                            }
                                        }
                                    },
                                    "links": {
                                        "next": {
                                            "operationId": "item",
                                            "parameters": {
                                                "id": "$response.body#/id"
                                            },
                                            "requestBody": {
                                                "a": 1
                                            },
                                            "description": "d",
                                            "server": {
                                                "url": "/"
                                            }
                                        }
                                    }
                                }
                            },
                            "callbacks": {
                                "paid": {
                                    "{$request.body#/url}": {
                                        "put": {
                                            "responses": {
                                                "200": {
                                                    "description": "ok"
                                                }
                                            }
                                        }
                                    },
                                    "x-c": true
                                }
                            },
                            "x-op": {
                                "a": [
                                    1
                                ]
                            }
                        },
                        "servers": [
                            {
                                "url": "/"
                            }
                        ],
                        "parameters": [
                            {
                                "name": "X-V",
                                "in": "header",
                                "schema": {
                                    "type": "string"
                                }
                            },
                            {
                                "name": "c",
                                "in": "cookie",
                                "content": {
                                    "application/json": {}
                                }
                            }
                        ],
                        "x-item": "x"
                    },
                    "/all": {
                        "$ref": "#/components/pathItems/all"
                    },
                    "x-paths": 0
                },
                "webhooks": {
                    "sold": {
                        "post": {
                            "responses": {
                                "200": {
                                    "description": "ok"
                                }
                            }
                        }
                    }
                },
                "components": {
                    "schemas": {
                        "Item": {
                            "type": "object",
                            "properties": {
                                "id": {
                                    "type": "string"
                                },
                                "note": {
                                    "type": "string",
                                    "nullable": true
                                }
                            }
                        },
                        "Any": true,
                        "Pet": {
                            "oneOf": [
                                {
                                    "$ref": "#/components/schemas/Item"
                                }
                            ],
                            "discriminator": {
                                "propertyName": "kind",
                                "mapping": {
                                    "item": "#/components/schemas/Item"
                                }
                            }
                        }
                    },
                    "responses": {
                        "item": {
                            "description": "one",
                            "content": {
                                "application/json": {
                                    "schema": {
                                        "$ref": "#/components/schemas/Item"
                                    },
                                    "examples": {
                                        "one": {
                                            "$ref": "#/components/examples/a~1b"
                                        }
                                    }
                                }
                            }
                        }
                    },
                    "parameters": {
                        "id": {
                            "name": "id",
                            "in": "path",
                            "required": true,
                            "schema": {
                                "type": "string"
                            }
                        },
                        "alias": {
                            "$ref": "#/components/parameters/id",
                            "summary": "s",
                            "description": "d"
                        },
                        "loop": {
                            "$ref": "#/components/parameters/loop"
                        }
                    },
                    "examples": {
                        "a/b": {
                            "summary": "s",
                            "description": "d",
                            "value": {
                                "id": "1"
                            }
                        },
                        "far": {
                            "externalValue": "https://a.example/e"
                        }
                    },
                    "requestBodies": {
                        "b": {
                            "content": {}
                        }
                    },
                    "headers": {
                        "H": {
                            "examples": {
                                "e": {
                                    "value": null
                                }
                            }
                        }
                    },
                    "securitySchemes": {
                        "key": {
                            "type": "apiKey",
                            "name": "k",
                            "in": "header",
                            "description": "d"
                        },
                        "token": {
                            "type": "http",
                            "scheme": "bearer",
                            "bearerFormat": "JWT"
                        },
                        "mutual": {
                            "type": "mutualTLS"
                        },
                        "login": {
                            "type": "oauth2",
                            "flows": {
                                "implicit": {
                                    "authorizationUrl": "https://a.example/a",
                                    "scopes": {}
                                },
                                "password": {
                                    "tokenUrl": "https://a.example/t",
                                    "refreshUrl": "https://a.example/r",
                                    "scopes": {
                                        "read": "d"
                                    }
                                },
                                "clientCredentials": {
                                    "tokenUrl": "https://a.example/t",
                                    "scopes": {}
                                },
                                "authorizationCode": {
                                    "authorizationUrl": "https://a.example/a",
                                    "tokenUrl": "https://a.example/t",
                                    "scopes": {}
                                }
                            }
                        },
                        "open": {
                            "type": "openIdConnect",
                            "openIdConnectUrl": "https://a.example/o",
                            "x-s": 1
                        }
                    },
                    "links": {
                        "l": {
                            "operationRef": "#/paths/~1all/get"
                        }
                    },
                    "callbacks": {
                        "c": {}
                    },
                    "pathItems": {
                        "all": {
                            "get": {
                                "responses": {}
                            }
                        }
                    },
                    "x-comp": []
                },
                "security": [
                    {
                        "key": []
                    }
                ],
                "tags": [
                    {
                        "name": "t",
                        "description": "d",
                        "externalDocs": {
                            "url": "https://a.example/t"
                        }
                    }
                ],
                "externalDocs": {
                    "url": "https://a.example/docs"
                },
                "x-root": {
                    "b": false
                }
            }
            """#
    )

    static let least = Fixture(
        testDescription: "a document with only what is required",
        text: #"{"openapi": "3.0.3", "info": {"title": "t", "version": "1"}, "paths": {}}"#
    )
}
