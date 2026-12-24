`esac` is the **closing keyword of a&#x20;**`case`**&#x20;statement** in Bash.

Interestingly, `esac` is simply `case` written backwards! 😄

### **Syntax**

```bash
case "$variable" in

    pattern1)
        # Commands
        ;;

    pattern2)
        # Commands
        ;;

    *)
        # Default case
        ;;

esac
```

### **Example from your Ansible script**

```bash
read -p "Enter your choice [1-3]: " choice

case $choice in

    1)
        echo "Installing Ansible..."
        ;;

    2)
        echo "Uninstalling Ansible..."
        ;;

    3)
        echo "Exiting..."
        exit 0
        ;;

    *)
        echo "Invalid choice!"
        ;;

esac
```

### **Important keywords**

| Keyword | Purpose                                |
| ------- | -------------------------------------- |
| `case`  | Starts the case statement              |
| `in`    | Begins pattern matching                |
| `1)`    | Matches option 1                       |
| `;;`    | Ends the current case option           |
| `*)`    | Default option (matches anything else) |
| `esac`  | Ends the entire case statement         |

### **Remember**

- `if` ends with `fi`.
- `case` ends with `esac`.
- `for`, `while` and `until` end with `done`.

These are Bash keywords you'll frequently use when writing DevOps automation scripts.
