$BaseUrl = "https://apibeta.aquacloud.io/v1"
$ApiKey = "YOUR_AQUACLOUD_API_KEY"

$headers = @{
    Authorization = "Bearer $ApiKey"
    Accept = "application/json"
}

Invoke-WebRequest -Method Get -Uri "$BaseUrl/models" -Headers $headers -UseBasicParsing
