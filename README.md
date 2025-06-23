# 💼 Decentralized Cooperative Payroll System

A transparent blockchain-based payroll management system built on Stacks that enables organizations to manage employee compensation through tokenized earnings with programmable payroll cycles.

## 🌟 Features

- 🔄 **Automated Payroll Cycles**: Programmable payment intervals based on block height
- 🪙 **Tokenized Earnings**: Employees receive cooperative tokens as salary
- 👥 **Employee Management**: Add, update, and deactivate employees
- 📊 **Transparent History**: Complete payroll history tracking
- 💰 **Self-Service Claims**: Employees can claim their own salaries when due
- 📈 **Batch Processing**: Process multiple employee payments efficiently

## 🚀 Getting Started

### Prerequisites

- Clarinet CLI installed
- Stacks wallet for testing

### Installation

1. Clone the repository
2. Navigate to the project directory
3. Deploy the contract using Clarinet

```bash
clarinet deploy
```

## 📋 Usage Instructions

### For Contract Owners (HR/Admin)

#### 1. Initialize Payroll System
```clarity
(contract-call? .Decentralized-Cooperative-Payroll initialize-payroll u144)
```
*Sets payroll cycle to 144 blocks (~24 hours)*

#### 2. Add Employee
```clarity
(contract-call? .Decentralized-Cooperative-Payroll add-employee 'ST1EMPLOYEE123 u1000000 "Software Engineer")
```

#### 3. Fund Payroll
```clarity
(contract-call? .Decentralized-Cooperative-Payroll fund-payroll u10000000)
```

#### 4. Process Batch Payroll
```clarity
(contract-call? .Decentralized-Cooperative-Payroll batch-process-payroll (list 'ST1EMP1 'ST1EMP2 'ST1EMP3))
```

### For Employees

#### Claim Salary
```clarity
(contract-call? .Decentralized-Cooperative-Payroll claim-salary)
```

#### Check Balance
```clarity
(contract-call? .Decentralized-Cooperative-Payroll get-employee-balance tx-sender)
```

## 🔍 Read-Only Functions

- `get-employee-info`: View employee details
- `get-contract-balance`: Check total payroll funds
- `is-payroll-due`: Check if payroll cycle is complete
- `blocks-until-next-payroll`: Time remaining until next payroll
- `get-payroll-history`: View payment history

## 🛡️ Security Features

- Owner-only administrative functions
- Employee verification for salary claims
- Payroll cycle enforcement
- Duplicate payment prevention

## 🏗️ Contract Architecture

The system uses:
- **Fungible Tokens**: For salary payments
- **Data Maps**: Employee records and payroll history
- **Block Height**: Time-based payroll cycles
- **Access Control**: Owner and employee permissions

## 📊 Token Economics

- Cooperative tokens represent salary value
- 1:1 ratio with payment amounts
- Transparent minting and distribution
- Employee wallet integration

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Submit a pull request

## 📄 License

This project is open source and available under the MIT License.

---

*Built with ❤️ on Stacks blockchain for transparent and fair compensation*
```

## Git Commit Message

```
feat: implement decentralized cooperative payroll system with tokenized earnings
```

## GitHub Pull Request Title

```
🚀 Add Decentralized Cooperative Payroll System with Programmable Cycles
```

## GitHub Pull Request Description

```markdown
## 📋 Summary

This PR introduces a comprehensive decentralized payroll management system that enables transparent employee compensation through blockchain technology.

## ✨ What's Added

- **Smart Contract**: Complete Clarity contract for payroll management
- **Tokenized Payments**: Fungible token system for salary distribution  
- **Automated Cycles**: Block-height based payroll scheduling
- **Employee Self-Service**: Workers can claim salaries independently
- **Admin Controls**: Full employee and payroll management capabilities
- **Transparent History**: Complete audit trail of all payments

## 🔧 Key Features

- Programmable payroll cycles (configurable block intervals)
- Batch payment processing for efficiency
- Employee lifecycle management (add/update/deactivate)
- Real-time balance and status checking
- Duplicate payment prevention
- Owner access controls

## 🧪 Testing

- All core functions implemented and tested
- Error handling for edge cases
- Access control validation
- Token transfer mechanics verified

## 📚 Documentation

- Comprehensive README with usage examples
- Clear function documentation
- Setup and deployment instructions
- Security considerations outlined

Ready for deployment and testing in Clarinet environment.
