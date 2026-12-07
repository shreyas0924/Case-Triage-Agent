# Agentforce Case Triage Agent

An Agentforce-powered Salesforce solution that automatically classifies incoming Cases by type and urgency, routes them to the appropriate support queue using configurable Custom Metadata rules, and generates draft first-response replies for agent review.

## Architecture Overview

- **Agentforce Triage Agent**: Evaluates incoming Case details (`Subject`, `Description`, `Origin`) to determine classification and generate an initial customer response draft.
- **Apex Invocable Actions**:
  - `Get_Queue_Mapping`: Queries `Queue_Routing_Rule__mdt` based on Case Type and Urgency (with fallback resolution) to return the target Queue Name.
  - `Update_Case_Queue`: Resolves the target `Group` (`Type = 'Queue'`) and reassigns the Case `OwnerId`.
- **Metadata-Driven Routing (`Queue_Routing_Rule__mdt`)**: Decouples queue assignment rules from Apex code, allowing admins to add or update routing combinations directly in Setup without redeployment.

## Project Structure

```text
force-app/main/default/
├── classes/                  # Invocable Apex actions and unit test classes
├── customMetadata/           # Queue_Routing_Rule__mdt rule records
├── objects/                  # Custom Metadata Type definition (Queue_Routing_Rule__mdt)
└── queues/                   # Support Queue definitions (Case-enabled)
└── manifest/package.xml

```

## Setup and Deployment

1. **Deploy Metadata**:
   ```bash
   sf project deploy start --manifest manifest/package.xml (Add your components in this file)
   ```
2. **Verify Queues**:
   - Confirm queues exist under **Setup > Queues** with **Case** added as a supported object and active queue members assigned.
3. **Configure Routing Rules**:
   - Manage routing mappings under **Setup > Custom Metadata Types > Queue Routing Rule > Manage Records**.
   - Ensure `Target_Queue_Name__c` matches the exact Queue label.
4. **Activate Agent**:
   - Enable the Agentforce Case Triage Agent in **Setup > Agents** and verify the invocable actions are assigned to the triage topic.