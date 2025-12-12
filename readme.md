# Project: azure-powerbi-embedded-schedular

## 1\. Overview

This project provides an automated solution to schedule the **Start (Resume)** and **Stop (Suspend)** times for Azure Power BI Embedded (A-SKU) capacities. The goal is to optimize cloud costs by ensuring resources only run during business hours. The solution includes robust error handling and automated email alerts via Azure Monitor.

**Architecture Components:**

  * **Azure Automation Account:** Hosts and executes the PowerShell Runbook.
  * **Managed Identity:** Securely authenticates without storing credentials.
  * **Log Analytics Workspace:** Stores job execution logs for auditing and monitoring.
  * **Azure Monitor Alerts:** Triggers email notifications immediately upon job failure.

-----

## 2\. Prerequisites

  * **Azure Subscription:** Active subscription with Owner/Contributor access.
  * **Power BI Embedded Resource:** An existing A-SKU capacity (e.g., `A1`, `A2`).
  * **Resource Group:** The resource group containing the Power BI capacity.

-----

## 3\. Implementation Steps

### Step 1: Create the Log Analytics Workspace (LAW)

*We create this first so we can link it immediately during the Automation Account setup.*

1.  Search for **"Log Analytics workspaces"** in the Azure Portal.
2.  Click **+ Create**.
3.  **Project details:**
      * **Subscription:** Select your subscription.
      * **Resource Group:** Select the same group as your Power BI resource (recommended).
      * **Name:** `law-powerbi-monitor`.
      * **Region:** Select the same region as your Power BI resource.
4.  Click **Review + Create** -\> **Create**.

### Step 2: Create the Automation Account

1.  Search for **"Automation Accounts"** in the Azure Portal.
2.  Click **+ Create**.
3.  **Basics:**
      * **Subscription:** Select your subscription.
      * **Resource Group:** Select your resource group.
      * **Name:** `aa-powerbi-scheduler`.
      * **Region:** Select the same region.
4.  Click **Review + Create** -\> **Create**.

### Step 3: Configure Managed Identity & Permissions

*This allows the script to log in as the "Automation Account" securely.*

1.  Go to your new **Automation Account**.
2.  In the left menu, under **Account Settings**, click **Identity**.
3.  On the **System assigned** tab, set Status to **On**. Click **Save** -\> **Yes**.
4.  **Assign Role (RBAC):**
      * Go to the **Resource Group** containing your Power BI capacity.
      * Click **Access control (IAM)** -\> **+ Add** -\> **Add role assignment**.
      * **Role:** Select **Contributor**.
      * **Members:** Select **Managed identity**.
      * **Select members:** Choose Subscription -\> **Automation Account** -\> Select `aa-powerbi-scheduler`.
      * Click **Review + assign**.

### Step 4: Configure Diagnostic Settings (Linking LAW)

*This ensures logs are sent to the workspace we created in Step 1.*

1.  Go to your **Automation Account**.
2.  Under **Monitoring**, click **Diagnostic settings**.
3.  Click **+ Add diagnostic setting**.
4.  **Name:** `Send-Logs-To-Workspace`.
5.  **Logs:** Check `JobLogs` and `JobStreams`.
6.  **Destination:** Check **Send to Log Analytics workspace**.
7.  **Workspace:** Select `law-powerbi-monitor` (created in Step 1).
8.  Click **Save**.

### Step 5: Create the PowerShell Runbook

1.  In the Automation Account, go to **Process Automation** -\> **Runbooks**.
2.  Click **+ Create a runbook**.
3.  **Name:** `PowerBI-Capacity-Scaler`.
4.  **Runbook type:** `PowerShell` (Version 5.1).
5.  Click **Create**.
6.  Paste the **Code** (provided in PowerBI-Capacity-Scaler.ps1).
7.  Click **Save** -\> **Publish**.

### Step 6: Create Schedules

1.  Open the `PowerBI-Capacity-Scaler` runbook.
2.  Click **Link to schedule**.
3.  **Add "Start" Schedule:**
      * **Schedule:** Create new -\> Name: `Daily-Start-0800` -\> Time: 8:00 AM -\> Recurrence: Daily.
      * **Parameters:**
          * `Action`: `Resume`
          * `CapacityName`: [Your Capacity Name]
          * `ResourceGroupName`: [Your RG Name]
          * `SubscriptionId`: [Your Subscription ID]
4.  **Add "Stop" Schedule:**
      * **Schedule:** Create new -\> Name: `Daily-Stop-1800` -\> Time: 6:00 PM -\> Recurrence: Daily.
      * **Parameters:** Same as above, but set `Action` to `Suspend`.

### Step 7: Set Up Alert Rules (Email Notification)

1.  Go to **Monitor** -\> **Alerts** -\> **Create rule**.
2.  **Signal:** Search for "Log" -\> Select **Custom log search**.
3.  **Query:**
    ```kusto
    AzureDiagnostics 
    | where ResourceProvider == "MICROSOFT.AUTOMATION" 
    | where Category == "JobLogs" 
    | where ResultType == "Failed" 
    | project TimeGenerated, RunbookName_s, ResultType, ResultDescription
    ```
4.  **Measurement:** Measure: Table rows | Aggregation: Count | Granularity: 5 mins.
5.  **Dimensions:** Split by `RunbookName_s` -\> Select "Select All" (Include future values).
6.  **Logic:** Operator: Greater than | Threshold: 0.
7.  **Actions:** Create Action Group (`Email-IT-Admin`) -\> Add your email address.
8.  **Details:** Name the rule `Alert-PowerBI-Scaler-Failure`.

-----

## 4\. Final PowerShell Code

Save this code into your repository as `PowerBI-Capacity-Scaler.ps1`.