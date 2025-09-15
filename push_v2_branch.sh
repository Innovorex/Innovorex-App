#!/bin/bash

# Script to push v2 branch to GitHub
# Run this after setting up GitHub authentication

echo "Pushing v2 branch to GitHub..."
git push -u origin v2

if [ $? -eq 0 ]; then
    echo "✅ Successfully pushed v2 branch to GitHub!"
    echo "View your branch at: https://github.com/Innovorex/Innovorex-App/tree/v2"
else
    echo "❌ Failed to push. Please ensure you have:"
    echo "1. GitHub authentication set up (token or SSH key)"
    echo "2. Push permissions to the repository"
    echo ""
    echo "To set up with personal access token:"
    echo "git remote set-url origin https://YOUR_USERNAME:YOUR_TOKEN@github.com/Innovorex/Innovorex-App.git"
    echo ""
    echo "To set up with SSH:"
    echo "git remote set-url origin git@github.com:Innovorex/Innovorex-App.git"
fi