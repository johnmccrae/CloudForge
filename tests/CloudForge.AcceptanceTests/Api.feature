Feature: CloudForge API

  Scenario: A monitoring probe checks the API
    When I request "/health"
    Then the response status is 200
    And the JSON field "status" is "healthy"

  Scenario: A client identifies the running application
    When I request "/version"
    Then the response status is 200
    And the JSON field "application" is "CloudForge"
