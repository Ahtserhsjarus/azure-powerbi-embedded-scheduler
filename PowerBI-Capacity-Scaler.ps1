<#
.DESCRIPTION
    Automates the Start (Resume) and Stop (Suspend) of Azure Power BI Embedded.
    REQUIRED: The Automation Account must be a 'Contributor' on the Resource Group.
#>

Param(
    [Parameter(Mandatory=$true)]
    [string]$ResourceGroupName,

    [Parameter(Mandatory=$true)]
    [string]$CapacityName,
    
    [Parameter(Mandatory=$true)]
    [string]$SubscriptionId,

    [Parameter(Mandatory=$true)]
    [ValidateSet("Resume", "Suspend")]
    [string]$Action
)

# Stop the script immediately if any error occurs (prevents false "Success" messages)
$ErrorActionPreference = "Stop"

# ---------------------------------------------------
# STEP 1: AUTHENTICATION
# ---------------------------------------------------
try {
    Write-Output "1. Logging in with Managed Identity..."
    
    # Prevents context confusion in Azure Automation
    Disable-AzContextAutosave -Scope Process | Out-Null
    
    # Login as the Automation Account
    $null = Connect-AzAccount -Identity
    
    # CRITICAL FIX: Force the script to look at your specific Subscription
    Write-Output "2. Setting Context to Subscription: $SubscriptionId"
    $null = Set-AzContext -SubscriptionId $SubscriptionId
}
catch {
    Write-Error "AUTHENTICATION ERROR: The Automation Account could not log in or find the subscription."
    Write-Error "ACTION REQUIRED: Go to your Resource Group > IAM > Add Role Assignment > Contributor > Select this Automation Account."
    throw $_
}

# ---------------------------------------------------
# STEP 2: EXECUTE ACTION
# ---------------------------------------------------
try {
    Write-Output "3. Target Resource: '$CapacityName' in Group: '$ResourceGroupName'"

    if ($Action -eq "Suspend") {
        Write-Output "   Action: Suspending (Stopping)..."
        Suspend-AzPowerBIEmbeddedCapacity -Name $CapacityName -ResourceGroupName $ResourceGroupName -PassThru
        Write-Output "   SUCCESS: Capacity is now SUSPENDED."
    }
    elseif ($Action -eq "Resume") {
        Write-Output "   Action: Resuming (Starting)..."
        Resume-AzPowerBIEmbeddedCapacity -Name $CapacityName -ResourceGroupName $ResourceGroupName -PassThru
        Write-Output "   SUCCESS: Capacity is now ACTIVE."
    }
}
catch {
    Write-Error "EXECUTION ERROR: Failed to perform '$Action' on '$CapacityName'."
    Write-Error "Details: $_"
    throw $_
}