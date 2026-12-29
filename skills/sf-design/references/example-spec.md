# Example solution spec

A minimal `SolutionSpecDelta` for a fictional "equipment request" feature in an existing org. Adapt the field names to the target org; every value here is a placeholder.

```yaml
apiVersion: sfspec/v1
kind: SolutionSpecDelta
metadata:
  name: equipment-requests
  version: 2
  targetOrg: <alias>
  namespace: ""            # empty for unmanaged; a package prefix otherwise
  baseline: "org retrieve 2026-12-01T14:00Z"
spec:
  goal:
    quote: "Managers should approve equipment requests in Salesforce instead of email."
    notThis: "Not a procurement or inventory system."
  naming:
    prefix: none
    objects: "Singular_Noun__c"
    fields: "Descriptive_Name__c"
    flows: "<Object>_<Action>_<RTF|SF|Sched>"
    permissionSets: "<Feature>_<Role>"
    reports: "<Feature> - <Measure>"
    labels: "Sentence case"
  referenceUI:
    match: "Case record page (Case_Record_Page), Dynamic Forms sections"
    technology: "Lightning record page with Dynamic Forms"
    new: "Approval history related list"
  approvers:
    - step: equipment approval
      role: "Department manager (User.ManagerId)"
  integrations: []
  resources:
    - type: CustomObject
      name: Equipment_Request__c
      op: add
      description: "One request for a piece of equipment by an employee; read by managers and IT."
      justification: "No standard object models an internal request with its own approval and lifecycle; Case is already used for customer service."
      requirements: [REQ-001]
      owner: "IT operations lead"
      decisions: ["D-01 IT lead 2026-11-30: separate from Case"]
      sharingModel: Private
    - type: CustomField
      name: Equipment_Request__c.Status__c
      op: add
      fieldType: Picklist
      values: [Draft, Submitted, Approved, Rejected, Fulfilled]
      restricted: true
      description: "Lifecycle stage; drives the approval flow and list views."
      requirements: [REQ-001, REQ-003]
      owner: "IT operations lead"
      decisions: []
      sensitive: false
    - type: CustomField
      name: Equipment_Request__c.Estimated_Cost__c
      op: add
      fieldType: Currency
      description: "Requester's cost estimate; used to route requests above the threshold."
      requirements: [REQ-004]
      owner: "Finance controller"
      decisions: ["D-03 Finance 2026-12-02: threshold 2500"]
      sensitive: true
    - type: CustomField
      name: Contact.Department__c
      op: modify
      exists: true
      foundAt: "objects/Contact/fields/Department__c.field-meta.xml"
      description: "Reused for routing; no change to the field itself."
      requirements: [REQ-004]
      owner: "HR systems admin"
      decisions: []
    - type: Flow
      name: Equipment_Request_Submit_RTF
      op: add
      processType: AutoLaunchedFlow
      trigger: "after save, when Status__c changes to Submitted"
      description: "Submits the request for manager approval and notifies the requester."
      requirements: [REQ-003]
      owner: "IT operations lead"
      decisions: []
      deliverAs: Draft
    - type: PermissionSet
      name: Equipment_Request_Requester
      op: add
      description: "Create and read own equipment requests."
      objectPermissions:
        Equipment_Request__c: [Read, Create, Edit]
      fieldPermissions:
        Equipment_Request__c.Status__c: Read
        Equipment_Request__c.Estimated_Cost__c: Edit
      requirements: [REQ-001]
      owner: "IT operations lead"
      decisions: []
  uniquenessKeys:
    - key: "none"
      note: "Several requests per employee are allowed; no dedupe key."
  openQuestions:
    - id: Q-01
      text: "[NEEDS CLARIFICATION] Who approves when the manager is out of office?"
      owner: "IT operations lead"
      blocks: [Equipment_Request_Submit_RTF]
status:
  approved: false
  approvedBy: null
  approvedAt: null
  realityCheck: null     # sf-verify report reference and time
```

## Validity rules (checked by sf-build before it generates anything)

- Every `type` is a real Metadata API type.
- Every resource has `description`, `requirements`, `owner`, `decisions`.
- Every `sensitive: true` field appears in at least one permission set's `fieldPermissions`.
- Every `CustomObject` and `ApexClass` with `op: add` has `justification`.
- Every resource name starts with `metadata.namespace` when one is set, and matches `spec.naming`.
- No `openQuestions` entry has a non-empty `blocks:` list touching a resource being built.
- `metadata.targetOrg` resolves in the org list.
